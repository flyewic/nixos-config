--!strict
-- Interactive, stateless Limine + Secure Boot + TPM2 setup wizard.
--
-- Live hardware/OS state is the state machine (no state file on disk).
-- Run `malm run secureboot` after each reboot and it picks up at the next step.

local malm = require("@malm")

local EFI_GLOBAL_GUID = "8be4df61-93ca-11d2-aa0d-00e098032b8c"

type ProbeState = {
    has_sudo: boolean,
    hostname: string,
    secure_boot: boolean,
    setup_mode: boolean,
    sbctl_available: boolean,
    sbctl_installed: boolean,
    custom_pk_enrolled: boolean,
    limine_bin: string?,
    limine_signed: boolean,
    booted_via_limine: boolean,
    limine_first_in_order: boolean,
    boot_current: string?,
    luks_dev: string?,
    has_tpm2_device: boolean,
    has_recovery_token: boolean,
    has_tpm2_token: boolean,
    non_tpm2_keyslots: number,
    old_boot_paths: { string },
    old_systemd_boot_ids: { string },
}

local function trim(s: string): string
    local trimmed = string.gsub(s, "^%s+", "")
    trimmed = string.gsub(trimmed, "%s+$", "")
    return trimmed
end

local function contains(list: { string }, needle: string): boolean
    for _, item in list do
        if item == needle then
            return true
        end
    end
    return false
end

local function die(ctx: malm.TaskContext, msg: string): never
    ctx.error(msg)
    error(msg)
end

local function is_valid_hostname(name: string): boolean
    return string.match(name, "^[A-Za-z0-9][A-Za-z0-9_%-]*$") ~= nil
end

local function is_valid_dev_path(path: string): boolean
    if string.match(path, "^/dev/[A-Za-z0-9_./%-]+$") == nil then
        return false
    end
    if string.find(path, "..", 1, true) ~= nil then
        return false
    end
    return true
end

local function read_efivar_flag(ctx: malm.TaskContext, name: string): boolean
    local path = `/sys/firmware/efi/efivars/{name}-{EFI_GLOBAL_GUID}`
    local res = ctx.try_capture({ "od", "-An", "-j4", "-N1", "-tu1", path })
    if res.code ~= 0 then
        return false
    end
    return trim(res.stdout) == "1"
end

-- Convert canonical GUID "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee" to UEFI mixed-endian lowercase hex.
local function guid_to_efi_hex(guid: string): string?
    local g1, g2, g3, g4, g5 =
        string.match(string.lower(guid), "^(%x%x%x%x%x%x%x%x)%-(%x%x%x%x)%-(%x%x%x%x)%-(%x%x%x%x)%-(%x%x%x%x%x%x%x%x%x%x%x%x)$")
    if g1 == nil or g2 == nil or g3 == nil or g4 == nil or g5 == nil then
        return nil
    end
    local function rev_bytes(hex: string): string
        local out = ""
        for i = #hex - 1, 1, -2 do
            out ..= string.sub(hex, i, i + 1)
        end
        return out
    end
    return rev_bytes(g1) .. rev_bytes(g2) .. rev_bytes(g3) .. g4 .. g5
end

local function pk_has_owner_guid(ctx: malm.TaskContext, guid: string): boolean
    local needle = guid_to_efi_hex(guid)
    if needle == nil then
        return false
    end
    local path = `/sys/firmware/efi/efivars/PK-{EFI_GLOBAL_GUID}`
    local res = ctx.try_capture({ "od", "-An", "-tx1", "-v", path })
    if res.code ~= 0 then
        return false
    end
    local hex = string.gsub(string.lower(res.stdout), "%s+", "")
    return string.find(hex, needle, 1, true) ~= nil
end

-- Resolve efibootmgr without ever running `nix run` as root.
-- For unprivileged reads, falls back to `nix run nixpkgs#efibootmgr`; for
-- privileged writes (`use_sudo = true`), requires an installed binary on PATH.
local function efibootmgr_cmd(ctx: malm.TaskContext, use_sudo: boolean, args: { string }): { string }?
    local bin = ctx.which("efibootmgr")
    local cmd: { string } = {}
    if use_sudo then
        if bin == nil then
            return nil
        end
        -- Pass bare "efibootmgr" so sudo resolves it via its trusted secure_path.
        table.insert(cmd, "sudo")
        table.insert(cmd, "--")
        table.insert(cmd, "efibootmgr")
    elseif bin ~= nil then
        table.insert(cmd, bin)
    else
        table.insert(cmd, "nix")
        table.insert(cmd, "run")
        table.insert(cmd, "nixpkgs#efibootmgr")
        table.insert(cmd, "--")
    end
    for _, a in args do
        table.insert(cmd, a)
    end
    return cmd
end

local function detect_luks_device(ctx: malm.TaskContext): string?
    local fm = ctx.try_capture({ "findmnt", "-n", "-o", "SOURCE", "--", "/" })
    if fm.code ~= 0 then
        return nil
    end
    local root_src = trim(fm.stdout)
    local root_dev = string.gsub(root_src, "%[.*%]$", "")
    if not is_valid_dev_path(root_dev) then
        return nil
    end
    local ls = ctx.try_capture({ "lsblk", "-nrpo", "PATH,TYPE,FSTYPE", "-s", "--", root_dev })
    if ls.code ~= 0 then
        return nil
    end
    for line in string.gmatch(ls.stdout .. "\n", "([^\n]*)\n") do
        local path, _kind, fstype = string.match(line, "^(%S+)%s+(%S+)%s+(%S+)")
        if path ~= nil and fstype == "crypto_LUKS" and is_valid_dev_path(path) then
            return path
        end
    end
    return nil
end

local function sudo_test(ctx: malm.TaskContext, flag: string, path: string): boolean
    return ctx.try_capture({ "sudo", "-n", "--", "test", flag, path }).code == 0
end

local function boot_is_vfat_esp(ctx: malm.TaskContext): boolean
    local res = ctx.try_capture({ "findmnt", "-n", "-o", "FSTYPE", "--", "/boot" })
    return res.code == 0 and trim(res.stdout) == "vfat"
end

local function refresh_sudo(ctx: malm.TaskContext)
    ctx.exec({ "sudo", "-v" })
end

local function probe_state(ctx: malm.TaskContext, has_sudo: boolean): ProbeState
    local host_res = ctx.try_capture({ "hostname" })
    local host_name = if host_res.code == 0 then trim(host_res.stdout) else "unknown"

    local secure_boot = read_efivar_flag(ctx, "SecureBoot")
    local setup_mode = read_efivar_flag(ctx, "SetupMode")

    local sbctl_available = ctx.which("sbctl") ~= nil
    local sbctl_installed = false
    local custom_pk_enrolled = false
    if sbctl_available then
        local sb_res = ctx.try_capture({ "sbctl", "status", "--json" })
        if sb_res.code == 0 then
            local ok_dec, data = pcall(ctx.json.decode, sb_res.stdout)
            if ok_dec and type(data) == "table" then
                sbctl_installed = data.installed == true
                if data.setup_mode == true then
                    setup_mode = true
                end
                if data.secure_boot == true then
                    secure_boot = true
                end
                if type(data.guid) == "string" and not setup_mode then
                    custom_pk_enrolled = pk_has_owner_guid(ctx, data.guid)
                end
            end
        end
    end

    local limine_bin: string? = nil
    if has_sudo then
        if sudo_test(ctx, "-f", "/boot/EFI/limine/BOOTX64.EFI") then
            limine_bin = "/boot/EFI/limine/BOOTX64.EFI"
        elseif sudo_test(ctx, "-f", "/boot/efi/limine/BOOTX64.EFI") then
            limine_bin = "/boot/efi/limine/BOOTX64.EFI"
        end
    end

    local limine_signed = false
    if has_sudo and sbctl_available and limine_bin ~= nil then
        -- sbctl verify --json returns is_signed as int8 (1=signed, 0=unsigned, -1=missing)
        -- and exits non-zero if any checked file is unsigned; match limine_bin exactly.
        local ver = ctx.try_capture({ "sudo", "-n", "--", "sbctl", "verify", "--json" })
        local ok_ver, entries = pcall(ctx.json.decode, ver.stdout)
        local target_low = string.lower(limine_bin)
        if ok_ver and type(entries) == "table" then
            for _, item in entries do
                if
                    type(item) == "table"
                    and type(item.file_name) == "string"
                    and string.lower(item.file_name) == target_low
                    and (item.is_signed == 1 or item.is_signed == true)
                then
                    limine_signed = true
                    break
                end
            end
        end
    end

    -- Run all remaining `sudo -n` probes BEFORE `efibootmgr` (which may fall back to
    -- `nix run nixpkgs#efibootmgr` on pre-Step-1 hosts and outlive sudo's 5-min cache).
    local luks_dev = detect_luks_device(ctx)
    local has_recovery_token = false
    local has_tpm2_token = false
    local non_tpm2_keyslots = 0
    if has_sudo and luks_dev ~= nil then
        local is_luks = ctx.try_capture({ "sudo", "-n", "--", "cryptsetup", "isLuks", "--type", "luks2", "--", luks_dev })
        if is_luks.code == 0 then
            local dump_res = ctx.try_capture({
                "sudo",
                "-n",
                "--",
                "cryptsetup",
                "luksDump",
                "--dump-json-metadata",
                "--",
                luks_dev,
            })
            if dump_res.code == 0 then
                local ok_meta, meta = pcall(ctx.json.decode, dump_res.stdout)
                if ok_meta and type(meta) == "table" then
                    -- Collect only volume-bound keyslot IDs (excludes unbound keyslots).
                    local bound_slots: { [string]: boolean } = {}
                    if type(meta.digests) == "table" then
                        for _, digest in pairs(meta.digests) do
                            if type(digest) == "table" and type(digest.keyslots) == "table" then
                                for _, slot_id in digest.keyslots do
                                    bound_slots[tostring(slot_id)] = true
                                end
                            end
                        end
                    end

                    -- Collect deduplicated keyslot IDs owned by systemd-tpm2 tokens.
                    local tpm2_slots: { [string]: boolean } = {}
                    if type(meta.tokens) == "table" then
                        for _, token in pairs(meta.tokens) do
                            if type(token) == "table" then
                                if token.type == "systemd-recovery" then
                                    has_recovery_token = true
                                elseif token.type == "systemd-tpm2" then
                                    has_tpm2_token = true
                                    if type(token.keyslots) == "table" then
                                        for _, slot_id in token.keyslots do
                                            tpm2_slots[tostring(slot_id)] = true
                                        end
                                    end
                                end
                            end
                        end
                    end

                    for slot_id, _ in pairs(bound_slots) do
                        if not tpm2_slots[slot_id] then
                            non_tpm2_keyslots += 1
                        end
                    end
                end
            end
        end
    end

    local old_boot_paths: { string } = {}
    if has_sudo and boot_is_vfat_esp(ctx) and not sudo_test(ctx, "-L", "/boot/EFI") and not sudo_test(ctx, "-L", "/boot/loader") then
        -- Only remove unambiguously systemd-boot/NixOS paths. Keep /boot/loader itself
        -- (systemd-boot-random-seed.service recreates /boot/loader/random-seed on every boot)
        -- and /boot/EFI/BOOT (may hold another OS or firmware fallback bootloader).
        for _, p in { "/boot/EFI/systemd", "/boot/EFI/nixos", "/boot/loader/entries", "/boot/loader/loader.conf" } do
            if sudo_test(ctx, "-e", p) and not sudo_test(ctx, "-L", p) then
                table.insert(old_boot_paths, p)
            end
        end
    end

    local efi_cmd = efibootmgr_cmd(ctx, false, { "-v" })
    local efi_dump = ""
    if efi_cmd ~= nil then
        local efi_res = ctx.try_capture(efi_cmd)
        if efi_res.code == 0 then
            efi_dump = efi_res.stdout
        end
    end
    local raw_current = string.match(efi_dump, "BootCurrent:%s*([0-9A-Fa-f]+)")
    local boot_current: string? = if raw_current ~= nil then string.upper(raw_current) else nil

    local booted_via_limine = false
    -- Unprivileged `bootctl status` exits 1 when /boot is mounted umask=0077,
    -- even though it still prints `Product: Limine ...` to stdout.
    local bc = ctx.try_capture({ "bootctl", "--no-pager", "status" })
    if string.find(string.lower(bc.stdout), "product:%s*limine") ~= nil then
        booted_via_limine = true
    elseif boot_current ~= nil then
        for line in string.gmatch(efi_dump .. "\n", "([^\n]*)\n") do
            local entry_id = string.match(line, "^Boot([0-9A-Fa-f]+)%*?%s+")
            if
                entry_id ~= nil
                and string.upper(entry_id) == boot_current
                and string.find(string.lower(line), "limine", 1, true) ~= nil
            then
                booted_via_limine = true
                break
            end
        end
    end

    local limine_first = false
    local raw_first = string.match(efi_dump, "BootOrder:%s*([0-9A-Fa-f]+)")
    local first_boot: string? = if raw_first ~= nil then string.upper(raw_first) else nil
    if first_boot ~= nil then
        for line in string.gmatch(efi_dump .. "\n", "([^\n]*)\n") do
            -- Require `*` (LOAD_OPTION_ACTIVE); firmware skips inactive entries.
            local entry_id = string.match(line, "^Boot([0-9A-Fa-f]+)%*%s+")
            if
                entry_id ~= nil
                and string.upper(entry_id) == first_boot
                and string.find(string.lower(line), "limine", 1, true) ~= nil
            then
                limine_first = true
                break
            end
        end
    end

    local tpm_res = ctx.try_capture({ "systemd-cryptenroll", "--tpm2-device=list" })
    local has_tpm2_device = tpm_res.code == 0
        and string.find(tpm_res.stdout, "/dev/tpmrm", 1, true) ~= nil

    local old_systemd_boot_ids: { string } = {}
    for line in string.gmatch(efi_dump .. "\n", "([^\n]*)\n") do
        local low = string.lower(line)
        if
            string.find(low, "linux boot manager", 1, true) ~= nil
            and string.find(low, "systemd-boot", 1, true) ~= nil
        then
            local raw_id = string.match(line, "^Boot([0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f])")
            if raw_id ~= nil then
                local id = string.upper(raw_id)
                if id ~= boot_current then
                    table.insert(old_systemd_boot_ids, id)
                end
            end
        end
    end

    return {
        has_sudo = has_sudo,
        hostname = host_name,
        secure_boot = secure_boot,
        setup_mode = setup_mode,
        sbctl_available = sbctl_available,
        sbctl_installed = sbctl_installed,
        custom_pk_enrolled = custom_pk_enrolled,
        limine_bin = limine_bin,
        limine_signed = limine_signed,
        booted_via_limine = booted_via_limine,
        limine_first_in_order = limine_first,
        boot_current = boot_current,
        luks_dev = luks_dev,
        has_tpm2_device = has_tpm2_device,
        has_recovery_token = has_recovery_token,
        has_tpm2_token = has_tpm2_token,
        non_tpm2_keyslots = non_tpm2_keyslots,
        old_boot_paths = old_boot_paths,
        old_systemd_boot_ids = old_systemd_boot_ids,
    }
end

local function step1_done(s: ProbeState): boolean
    return s.sbctl_installed and s.limine_bin ~= nil and s.limine_signed
end

local function step2_done(s: ProbeState): boolean
    return step1_done(s) and (s.setup_mode or s.custom_pk_enrolled)
end

local function step3_done(s: ProbeState): boolean
    return s.secure_boot and s.custom_pk_enrolled
end

local function step4_done(s: ProbeState): boolean
    return step3_done(s) and s.has_tpm2_token
end

local function step5_done(s: ProbeState): boolean
    return step4_done(s) and #s.old_boot_paths == 0 and #s.old_systemd_boot_ids == 0
end

local function next_step(s: ProbeState): string
    if not step1_done(s) then
        return "1"
    elseif not step2_done(s) then
        return "2"
    elseif s.setup_mode then
        return "3"
    elseif not step3_done(s) then
        return "3b"
    elseif not step4_done(s) then
        return "4"
    elseif not step5_done(s) then
        return "5"
    else
        return "done"
    end
end

local function print_checklist(ctx: malm.TaskContext, s: ProbeState)
    local cur = next_step(s)
    local function st(done: boolean, id: string): "done" | "next" | "todo"
        if done then
            return "done"
        elseif cur == id or (id == "3" and cur == "3b") then
            return "next"
        else
            return "todo"
        end
    end

    local function badge(ok_val: boolean, yes_txt: string?, no_txt: string?): string
        return if ok_val
            then ctx.style.green(yes_txt or "yes")
            else ctx.style.dim(no_txt or "no")
    end

    ctx.ui.steps(`Limine + Secure Boot + TPM2 ({s.hostname})`, {
        { status = st(step1_done(s), "1"), label = "Switch to Limine & sign EFI binary" },
        { status = st(step2_done(s), "2"), label = "Enter BIOS Setup Mode", detail = "clear OEM Secure Boot keys" },
        { status = st(step3_done(s), "3"), label = "Enroll keys & enable Secure Boot", detail = "--microsoft --firmware-builtin" },
        { status = st(step4_done(s), "4"), label = "Enroll TPM2 auto-unlock on PCR 7", detail = s.luks_dev or "no LUKS2 root" },
        { status = st(step5_done(s), "5"), label = "Clean up old systemd-boot files & NVRAM entry" },
    })

    local rows: { { string } } = {
        {
            "Bootloader",
            `{badge(s.booted_via_limine, "Limine", "other")} (BootCurrent={s.boot_current or "?"}, first={badge(s.limine_first_in_order)})`,
        },
        {
            "Secure Boot",
            `{badge(s.secure_boot, "enabled", "disabled")} | Setup Mode: {badge(s.setup_mode, "enabled", "disabled")} | Custom PK: {badge(s.custom_pk_enrolled)}`,
        },
        {
            "Limine EFI",
            `keys={badge(s.sbctl_installed, "present", "missing")} | signed={badge(s.limine_signed)} ({s.limine_bin or "not installed"})`,
        },
        {
            "TPM2 / LUKS",
            `tpm2={badge(s.has_tpm2_device)} | {s.luks_dev or "none"} (recovery={badge(s.has_recovery_token)}, tpm2={badge(s.has_tpm2_token)}, slots={s.non_tpm2_keyslots})`,
        },
    }
    if #s.old_boot_paths > 0 or #s.old_systemd_boot_ids > 0 then
        local paths = if #s.old_boot_paths > 0 then table.concat(s.old_boot_paths, " ") else "none"
        local ids = if #s.old_systemd_boot_ids > 0
            then table.concat(s.old_systemd_boot_ids, " ")
            else "none"
        table.insert(rows, { "Leftovers", `paths=[{paths}] nvram=[{ids}]` })
    end
    ctx.ui.kv("Live probes", rows)
    ctx.print("")
end

local function do_step2(ctx: malm.TaskContext)
    ctx.ui.panel("Step 2: Enter BIOS Setup Mode", {
        '1. Clear/reset Secure Boot keys ("Erase all Secure Boot Settings" / "Reset to Setup Mode").',
        "2. Leave Secure Boot DISABLED for this boot.",
        "3. Save and exit, boot into NixOS via Limine, then run: malm run secureboot",
    })
    if ctx.confirm("Reboot into UEFI firmware now (systemctl reboot --firmware-setup)?", false) then
        ctx.exec({ "systemctl", "reboot", "--firmware-setup" })
    end
end

local function do_step3b_enable_sb(ctx: malm.TaskContext)
    ctx.ui.panel("Step 3 (finish): Enable Secure Boot in BIOS", {
        "Your custom Secure Boot keys are enrolled, but Secure Boot is still disabled.",
        "1. Enable Secure Boot in UEFI/BIOS settings.",
        "2. Save and exit, boot into NixOS via Limine, then run: malm run secureboot",
    })
    if ctx.confirm("Reboot into UEFI firmware now (systemctl reboot --firmware-setup)?", false) then
        ctx.exec({ "systemctl", "reboot", "--firmware-setup" })
    end
end

local function do_step1(ctx: malm.TaskContext, s: ProbeState, host_override: string)
    local target_host = if host_override ~= "" then host_override else s.hostname
    if not is_valid_hostname(target_host) then
        die(ctx, `Invalid host name '{target_host}' (expected [A-Za-z0-9][A-Za-z0-9_-]*).`)
        return
    end
    ctx.info(`Checking that flake host '{target_host}' enables boot.loader.limine.secureBoot...`)
    local eval_res = ctx.try_capture({
        "nix",
        "eval",
        "--json",
        `.#nixosConfigurations.{target_host}.config.boot.loader.limine.secureBoot.enable`,
    })
    if eval_res.code ~= 0 or trim(eval_res.stdout) ~= "true" then
        die(
            ctx,
            `Host '{target_host}' does not enable boot.loader.limine.secureBoot. Swap 'boot' for 'limine-secure-boot' and 'tpm2' in modules/hosts/<host>/default.nix first (or pass host=<name>).`
        )
    end

    ctx.info(`Step 1: Switch '{target_host}' to Limine (auto-generates /var/lib/sbctl keys and signs Limine).`)
    if not ctx.confirm(`Run 'nh os switch . -H {target_host}' now?`, true) then
        return
    end
    ctx.exec({ "nh", "os", "switch", ".", "-H", target_host })

    refresh_sudo(ctx)
    local after = probe_state(ctx, true)
    if not after.sbctl_installed then
        die(ctx, "sbctl keys were not generated in /var/lib/sbctl.")
    end
    if after.limine_bin == nil then
        die(ctx, "Limine EFI binary was not installed under /boot/EFI/limine/.")
    end
    if not after.limine_signed then
        die(ctx, `Limine EFI binary ({after.limine_bin}) is not signed.`)
    end
    if not after.limine_first_in_order then
        ctx.warn("Limine is not first in UEFI BootOrder. Check 'efibootmgr -v' before rebooting.")
    end

    local df_res = ctx.try_capture({ "df", "--output=pcent", "/boot" })
    if df_res.code == 0 then
        local pct_str = string.match(df_res.stdout, "(%d+)%%")
        local pct = if pct_str ~= nil then tonumber(pct_str) else nil
        if pct ~= nil and pct >= 85 then
            ctx.warn(`/boot is {pct}% full. Check 'df -h /boot'.`)
        end
    end

    ctx.ok(`Limine is installed, signed ({after.limine_bin}), and ready.`)
    ctx.print("")
    if after.secure_boot and not after.custom_pk_enrolled then
        ctx.warn("OEM Secure Boot is currently enabled; clear Secure Boot keys in BIOS so Limine can boot.")
    end
    if not after.setup_mode and not (after.secure_boot and after.custom_pk_enrolled) then
        do_step2(ctx)
    end
end

local function do_step3_enroll(ctx: malm.TaskContext, s: ProbeState)
    if not s.setup_mode then
        die(ctx, "BIOS is not in Setup Mode.")
        return
    end
    if not s.booted_via_limine then
        die(
            ctx,
            `Refusing to enroll keys: current boot was not via Limine (BootCurrent={s.boot_current or "?"}). Boot via Limine first so enabling Secure Boot cannot lock you out.`
        )
        return
    end
    if not s.limine_signed then
        die(ctx, "Refusing to enroll keys: Limine EFI binary is not signed!")
        return
    end
    if not s.limine_first_in_order then
        die(ctx, "Refusing to enroll keys: active Limine entry is not first in UEFI BootOrder.")
        return
    end

    ctx.info("Step 3: Enroll Secure Boot keys (--microsoft --firmware-builtin).")
    ctx.print("Keeping Microsoft + firmware-builtin keys prevents OEM/dGPU option ROMs from failing at POST.")
    if not ctx.confirm("Run 'sudo sbctl enroll-keys --microsoft --firmware-builtin'?", true) then
        return
    end
    ctx.exec({ "sudo", "sbctl", "enroll-keys", "--microsoft", "--firmware-builtin" })

    refresh_sudo(ctx)
    local after = probe_state(ctx, true)
    if after.setup_mode then
        die(ctx, "Setup Mode is still enabled after enrolling keys.")
    end
    if not after.limine_signed then
        die(ctx, "Limine EFI binary no longer verifies as signed.")
    end
    ctx.ok("Keys enrolled and Setup Mode is now disabled.")
    ctx.print("")
    do_step3b_enable_sb(ctx)
end

local function do_step4_tpm2(ctx: malm.TaskContext, s: ProbeState)
    if not (s.secure_boot and s.custom_pk_enrolled) then
        die(ctx, "Refusing to enroll TPM2 until Secure Boot is active with your custom sbctl PK (PCR 7 would not match).")
        return
    end
    if not s.booted_via_limine then
        die(
            ctx,
            `Refusing to enroll TPM2: current boot was not via Limine (BootCurrent={s.boot_current or "?"}).`
        )
    end
    if not s.has_tpm2_device then
        die(ctx, "No TPM2 device found (/dev/tpmrm*).")
    end
    local luks_dev = s.luks_dev
    if luks_dev == nil then
        die(ctx, "Could not detect a LUKS2 partition backing /.")
        return
    end
    if s.non_tpm2_keyslots < 1 then
        die(ctx, `No existing passphrase/recovery keyslot found on {luks_dev}; refusing to proceed.`)
    end

    ctx.info(`Step 4: Enroll TPM2 auto-unlock on {luks_dev} (PCR 7).`)
    if not s.has_recovery_token then
        if ctx.confirm("Generate a backup LUKS recovery key first (recommended; save it in Bitwarden)?", true) then
            ctx.exec({ "sudo", "--", "systemd-cryptenroll", "--recovery-key", "--", luks_dev })
            ctx.prompt("Save that recovery key somewhere safe, then press Enter to continue...", {
                allow_empty = true,
            })
        end
    else
        ctx.ok(`Backup recovery key token already present on {luks_dev}.`)
    end

    if not ctx.confirm(`Enroll TPM2 on {luks_dev} bound to PCR 7?`, true) then
        return
    end
    ctx.exec({
        "sudo",
        "--",
        "systemd-cryptenroll",
        "--tpm2-device=auto",
        "--tpm2-pcrs=7",
        "--",
        luks_dev,
    })

    refresh_sudo(ctx)
    local after = probe_state(ctx, true)
    if not after.has_tpm2_token then
        die(ctx, "systemd-tpm2 token did not appear in luksDump.")
    end
    ctx.ok(`TPM2 auto-unlock enrolled on {luks_dev} (PCR 7).`)
    ctx.print("Reboot to verify it skips the LUKS prompt, then run 'malm run secureboot' once more for optional cleanup.")
    ctx.print("")
    if ctx.confirm("Reboot now (systemctl reboot)?", false) then
        ctx.exec({ "systemctl", "reboot" })
    end
end

local function do_step5_cleanup(ctx: malm.TaskContext, s: ProbeState)
    if not (s.secure_boot and s.custom_pk_enrolled) then
        die(ctx, "Refusing cleanup: Secure Boot is not enabled with your custom sbctl PK.")
        return
    end
    if not s.booted_via_limine then
        die(ctx, "Refusing cleanup: not currently booted via Limine.")
    end
    if not s.limine_first_in_order then
        die(ctx, "Refusing cleanup: Limine is not first in UEFI BootOrder.")
    end
    if not s.limine_signed then
        die(ctx, "Refusing cleanup: Limine binary is not signed.")
    end

    local cleanup_lines: { string } = {}
    for _, p in s.old_boot_paths do
        table.insert(cleanup_lines, `remove {p}`)
    end
    for _, id in s.old_systemd_boot_ids do
        table.insert(cleanup_lines, `delete UEFI NVRAM entry Boot{id}`)
    end
    ctx.ui.panel("Step 5: Clean up old systemd-boot leftovers", cleanup_lines)

    if ctx.confirm("Delete these old systemd-boot leftovers now?", false) then
        if #s.old_boot_paths > 0 then
            if not boot_is_vfat_esp(ctx) or sudo_test(ctx, "-L", "/boot/EFI") then
                die(ctx, "Refusing cleanup: /boot is not a mounted vfat ESP or /boot/EFI is a symlink.")
                return
            end
            local rm_cmd: { string } = { "sudo", "--", "rm", "-rf", "--one-file-system", "--" }
            for _, p in s.old_boot_paths do
                if sudo_test(ctx, "-L", p) then
                    die(ctx, `Refusing cleanup: {p} is a symlink.`)
                    return
                end
                table.insert(rm_cmd, p)
            end
            ctx.exec(rm_cmd)
        end
        for _, id in s.old_systemd_boot_ids do
            local del_cmd = efibootmgr_cmd(ctx, true, { "-b", id, "-B" })
            if del_cmd == nil then
                die(ctx, "efibootmgr not found on PATH; switch to a generation with limine-secure-boot first.")
                return
            end
            ctx.exec(del_cmd)
        end
        ctx.ok("Cleanup complete.")
        ctx.exec({ "df", "-h", "/boot" })
    else
        ctx.info("Skipped cleanup. You can run 'malm run secureboot' again anytime.")
    end
end

local function do_reenroll(ctx: malm.TaskContext, s: ProbeState)
    if not (s.secure_boot and s.custom_pk_enrolled) then
        die(ctx, "Refusing to re-enroll TPM2: Secure Boot is not enabled with your custom sbctl PK.")
        return
    end
    if not s.booted_via_limine then
        die(ctx, "Refusing to re-enroll TPM2: not currently booted via Limine.")
    end
    if not s.has_tpm2_device then
        die(ctx, "No TPM2 device found (/dev/tpmrm*).")
    end
    local luks_dev = s.luks_dev
    if luks_dev == nil then
        die(ctx, "Could not detect a LUKS2 partition backing /.")
        return
    end
    if s.non_tpm2_keyslots < 1 then
        die(ctx, `Refusing to wipe TPM2 slot: no passphrase or recovery keyslot found on {luks_dev}!`)
    end

    ctx.info(`Re-enrolling TPM2 on {luks_dev} bound to current PCR 7 (existing passphrase/recovery slots are kept).`)
    if
        not ctx.confirm(
            `Run 'sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 {luks_dev}'?`,
            true
        )
    then
        return
    end
    ctx.exec({
        "sudo",
        "--",
        "systemd-cryptenroll",
        "--wipe-slot=tpm2",
        "--tpm2-device=auto",
        "--tpm2-pcrs=7",
        "--",
        luks_dev,
    })

    refresh_sudo(ctx)
    local after = probe_state(ctx, true)
    if not after.has_tpm2_token then
        die(ctx, "systemd-tpm2 token did not appear after re-enrollment.")
    end
    ctx.ok(`TPM2 re-enrolled on {luks_dev} (PCR 7).`)
end

local M = {}

function M.run(ctx: malm.TaskContext)
    local action = ctx.args.action or "continue"
    local host_override = ctx.args.host or ""

    if ctx.is_root() then
        die(ctx, "Run as your normal user, not root (this task calls sudo where needed).")
    end
    if not ctx.fs.is_file("/etc/NIXOS") then
        die(ctx, "This task only runs on NixOS.")
    end
    if not ctx.fs.is_dir("/sys/firmware/efi/efivars") then
        die(ctx, "Not booted in UEFI mode (/sys/firmware/efi/efivars missing).")
    end
    if action ~= "status" and not ctx.is_tty() then
        die(ctx, `Interactive terminal required for '{action}'. Use 'status' for non-interactive checks.`)
        return
    end
    if action ~= "status" and ctx.yes then
        die(ctx, "Refusing --yes: this wizard performs firmware, reboot, and /boot cleanup steps that require interactive confirmation.")
        return
    end

    local has_sudo = false
    if ctx.is_tty() or ctx.try_capture({ "sudo", "-n", "true" }).code == 0 then
        ctx.exec({ "sudo", "-v" })
        has_sudo = true
    else
        ctx.warn("Running non-interactively without sudo; /boot and LUKS probes are skipped.")
    end

    local state = probe_state(ctx, has_sudo)
    print_checklist(ctx, state)

    if action == "status" then
        return
    elseif action == "re-enroll" then
        do_reenroll(ctx, state)
        return
    end

    local cur = next_step(state)
    if cur == "1" then
        do_step1(ctx, state, host_override)
    elseif cur == "2" then
        do_step2(ctx)
    elseif cur == "3" then
        do_step3_enroll(ctx, state)
    elseif cur == "3b" then
        do_step3b_enable_sb(ctx)
    elseif cur == "4" then
        do_step4_tpm2(ctx, state)
    elseif cur == "5" then
        do_step5_cleanup(ctx, state)
    else
        ctx.ok("All steps complete: Limine + Secure Boot + TPM2 auto-unlock are active and /boot is clean.")
        ctx.print("If a BIOS update ever changes PCR 7, run: malm run secureboot re-enroll")
    end
end

return M
