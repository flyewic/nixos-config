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

local function efibootmgr_cmd(ctx: malm.TaskContext, use_sudo: boolean, args: { string }): { string }
    local cmd: { string } = {}
    if use_sudo then
        table.insert(cmd, "sudo")
    end
    if ctx.which("efibootmgr") ~= nil then
        table.insert(cmd, "efibootmgr")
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
    local fm = ctx.try_capture({ "findmnt", "-n", "-o", "SOURCE", "/" })
    if fm.code ~= 0 then
        return nil
    end
    local root_src = trim(fm.stdout)
    local root_dev = string.gsub(root_src, "%[.*%]$", "")
    local ls = ctx.try_capture({ "lsblk", "-nrpo", "PATH,TYPE,FSTYPE", "-s", root_dev })
    if ls.code ~= 0 then
        return nil
    end
    for line in string.gmatch(ls.stdout .. "\n", "([^\n]*)\n") do
        local path, _kind, fstype = string.match(line, "^(%S+)%s+(%S+)%s+(%S+)")
        if path ~= nil and fstype == "crypto_LUKS" then
            return path
        end
    end
    return nil
end

local function sudo_test(ctx: malm.TaskContext, flag: string, path: string): boolean
    return ctx.try_capture({ "sudo", "-n", "test", flag, path }).code == 0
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
        -- sbctl verify exits non-zero if any unrelated EFI file (e.g. Limine kernels
        -- or old systemd-boot files) is unsigned; inspect Limine's line directly.
        local ver = ctx.try_capture({ "sudo", "-n", "sbctl", "verify" })
        local combined = string.lower(ver.stdout .. "\n" .. ver.stderr)
        if string.find(combined, "limine/bootx64.efi is signed", 1, true) ~= nil then
            limine_signed = true
        end
    end

    local efi_res = ctx.try_capture(efibootmgr_cmd(ctx, false, { "-v" }))
    local efi_dump = if efi_res.code == 0 then efi_res.stdout else ""
    local boot_current = string.match(efi_dump, "BootCurrent:%s*([0-9A-Fa-f]+)")

    local booted_via_limine = false
    -- Unprivileged `bootctl status` exits 1 when /boot is mounted umask=0077,
    -- even though it still prints `Product: Limine ...` to stdout.
    local bc = ctx.try_capture({ "bootctl", "--no-pager", "status" })
    if string.find(string.lower(bc.stdout), "product:%s*limine") ~= nil then
        booted_via_limine = true
    elseif boot_current ~= nil then
        for line in string.gmatch(efi_dump .. "\n", "([^\n]*)\n") do
            if
                string.match(line, `^Boot{boot_current}%*?%s+`) ~= nil
                and string.find(string.lower(line), "limine", 1, true) ~= nil
            then
                booted_via_limine = true
                break
            end
        end
    end

    local limine_first = false
    local first_boot = string.match(efi_dump, "BootOrder:%s*([0-9A-Fa-f]+)")
    if first_boot ~= nil then
        for line in string.gmatch(efi_dump .. "\n", "([^\n]*)\n") do
            if
                string.match(line, `^Boot{first_boot}%*?%s+`) ~= nil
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

    local luks_dev = detect_luks_device(ctx)
    local has_recovery_token = false
    local has_tpm2_token = false
    local non_tpm2_keyslots = 0
    if has_sudo and luks_dev ~= nil then
        local is_luks = ctx.try_capture({ "sudo", "-n", "cryptsetup", "isLuks", "--type", "luks2", luks_dev })
        if is_luks.code == 0 then
            local dump_res = ctx.try_capture({ "sudo", "-n", "cryptsetup", "luksDump", luks_dev })
            if dump_res.code == 0 then
                local dump = dump_res.stdout
                has_recovery_token = string.find(dump, "systemd-recovery", 1, true) ~= nil
                has_tpm2_token = string.find(dump, "systemd-tpm2", 1, true) ~= nil

                local in_slots = false
                local total_slots = 0
                local tpm2_slots = 0
                for line in string.gmatch(dump .. "\n", "([^\n]*)\n") do
                    if line == "Keyslots:" then
                        in_slots = true
                    elseif line == "Tokens:" then
                        in_slots = false
                    elseif in_slots and string.match(line, "^  %d+: luks2") ~= nil then
                        total_slots += 1
                    end
                    if string.find(line, "systemd-tpm2", 1, true) ~= nil then
                        tpm2_slots += 1
                    end
                end
                non_tpm2_keyslots = total_slots - tpm2_slots
            end
        end
    end

    local old_boot_paths: { string } = {}
    if has_sudo then
        for _, p in { "/boot/EFI/systemd", "/boot/EFI/nixos", "/boot/loader" } do
            if sudo_test(ctx, "-e", p) then
                table.insert(old_boot_paths, p)
            end
        end
        -- Only treat /boot/EFI/BOOT as leftover systemd-boot when Limine is installed
        -- under /boot/EFI/limine (not efiInstallAsRemovable).
        if
            limine_bin ~= nil
            and string.find(string.lower(limine_bin), "/boot/efi/limine/", 1, true) == 1
            and sudo_test(ctx, "-e", "/boot/EFI/BOOT")
        then
            table.insert(old_boot_paths, "/boot/EFI/BOOT")
        end
    end

    local old_systemd_boot_ids: { string } = {}
    for line in string.gmatch(efi_dump .. "\n", "([^\n]*)\n") do
        local low = string.lower(line)
        if
            string.find(low, "linux boot manager", 1, true) ~= nil
            and string.find(low, "systemd-boot", 1, true) ~= nil
        then
            local id = string.match(line, "^Boot([0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f])")
            if id ~= nil and id ~= boot_current then
                table.insert(old_systemd_boot_ids, id)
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
    return step1_done(s) and (s.secure_boot or s.setup_mode or s.custom_pk_enrolled)
end

local function step3_done(s: ProbeState): boolean
    return s.secure_boot
end

local function step4_done(s: ProbeState): boolean
    return s.secure_boot and s.has_tpm2_token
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
    local function mark(done: boolean, id: string): string
        if done then
            return "[done]"
        elseif cur == id or (id == "3" and cur == "3b") then
            return "[next]"
        else
            return "[todo]"
        end
    end

    local function yn(b: boolean): string
        return if b then "yes" else "no"
    end

    ctx.print("")
    ctx.print(`Limine + Secure Boot + TPM2 status ({s.hostname})`)
    ctx.print(`  {mark(step1_done(s), "1")} 1. Switch to Limine & sign EFI binary`)
    ctx.print(`  {mark(step2_done(s), "2")} 2. Enter BIOS Setup Mode (clear OEM Secure Boot keys)`)
    ctx.print(`  {mark(step3_done(s), "3")} 3. Enroll keys (--microsoft --firmware-builtin) & enable Secure Boot`)
    ctx.print(`  {mark(step4_done(s), "4")} 4. Enroll TPM2 auto-unlock on PCR 7 ({s.luks_dev or "no LUKS2 root"})`)
    ctx.print(`  {mark(step5_done(s), "5")} 5. Clean up old systemd-boot files & NVRAM entry`)
    ctx.print("")
    ctx.print("Live probes:")
    ctx.print(
        `  Booted via Limine: {yn(s.booted_via_limine)} (BootCurrent={s.boot_current or "?"}, LimineFirst={yn(s.limine_first_in_order)})`
    )
    ctx.print(
        `  Secure Boot: {if s.secure_boot then "enabled" else "disabled"} | Setup Mode: {if s.setup_mode then "enabled" else "disabled"} | Custom PK enrolled: {yn(s.custom_pk_enrolled)}`
    )
    ctx.print(
        `  sbctl keys: {if s.sbctl_installed then "present" else "missing"} | Limine signed: {yn(s.limine_signed)} ({s.limine_bin or "not installed"})`
    )
    ctx.print(
        `  TPM2 device: {yn(s.has_tpm2_device)} | LUKS2 root: {s.luks_dev or "none"} (recovery={yn(s.has_recovery_token)}, tpm2={yn(s.has_tpm2_token)}, non-tpm2-slots={s.non_tpm2_keyslots})`
    )
    if #s.old_boot_paths > 0 or #s.old_systemd_boot_ids > 0 then
        local paths = if #s.old_boot_paths > 0 then table.concat(s.old_boot_paths, " ") else "none"
        local ids = if #s.old_systemd_boot_ids > 0
            then table.concat(s.old_systemd_boot_ids, " ")
            else "none"
        ctx.print(`  Leftover systemd-boot: paths=[{paths}] nvram=[{ids}]`)
    end
    ctx.print("")
end

local function do_step2(ctx: malm.TaskContext)
    ctx.info("Step 2: Enter BIOS Setup Mode.")
    ctx.print("In your UEFI/BIOS Secure Boot settings:")
    ctx.print('  1. Clear/reset Secure Boot keys ("Erase all Secure Boot Settings" / "Reset to Setup Mode").')
    ctx.print("  2. Leave Secure Boot DISABLED for this boot.")
    ctx.print("  3. Save and exit. Boot into NixOS via Limine, then run:")
    ctx.print("       malm run secureboot")
    ctx.print("")
    if ctx.confirm("Reboot into UEFI firmware now (systemctl reboot --firmware-setup)?", false) then
        ctx.exec({ "systemctl", "reboot", "--firmware-setup" })
    end
end

local function do_step3b_enable_sb(ctx: malm.TaskContext)
    ctx.info("Step 3 (finish): Enable Secure Boot in BIOS.")
    ctx.print("Your custom Secure Boot keys are enrolled, but Secure Boot is still disabled.")
    ctx.print("In your UEFI/BIOS settings:")
    ctx.print("  1. Enable Secure Boot.")
    ctx.print("  2. Save and exit. Boot into NixOS via Limine, then run:")
    ctx.print("       malm run secureboot")
    ctx.print("")
    if ctx.confirm("Reboot into UEFI firmware now (systemctl reboot --firmware-setup)?", false) then
        ctx.exec({ "systemctl", "reboot", "--firmware-setup" })
    end
end

local function do_step1(ctx: malm.TaskContext, s: ProbeState, host_override: string)
    local target_host = if host_override ~= "" then host_override else s.hostname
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
    if not after.setup_mode and not after.secure_boot then
        do_step2(ctx)
    end
end

local function do_step3_enroll(ctx: malm.TaskContext, s: ProbeState)
    if not s.setup_mode then
        die(ctx, "BIOS is not in Setup Mode.")
    end
    if not s.limine_signed then
        die(ctx, "Refusing to enroll keys: Limine EFI binary is not signed!")
    end
    if not s.limine_first_in_order then
        ctx.warn("Limine is not first in UEFI BootOrder; make sure Limine is selected when you enable Secure Boot.")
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
    if not s.secure_boot then
        die(ctx, "Refusing to enroll TPM2 while Secure Boot is disabled (PCR 7 would not match).")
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
            ctx.exec({ "sudo", "systemd-cryptenroll", "--recovery-key", luks_dev })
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
        "systemd-cryptenroll",
        "--tpm2-device=auto",
        "--tpm2-pcrs=7",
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
    if not s.secure_boot then
        die(ctx, "Refusing cleanup: Secure Boot is not enabled.")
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

    ctx.info("Step 5: Clean up leftover systemd-boot files and NVRAM entries.")
    if #s.old_boot_paths > 0 then
        ctx.print("Files/directories to remove from /boot:")
        for _, p in s.old_boot_paths do
            ctx.print(`  - {p}`)
        end
    end
    if #s.old_systemd_boot_ids > 0 then
        ctx.print("UEFI NVRAM entries to remove:")
        for _, id in s.old_systemd_boot_ids do
            ctx.print(`  - Boot{id}`)
        end
    end
    ctx.print("")

    if ctx.confirm("Delete these old systemd-boot leftovers now?", false) then
        if #s.old_boot_paths > 0 then
            local rm_cmd: { string } = { "sudo", "rm", "-rf" }
            for _, p in s.old_boot_paths do
                table.insert(rm_cmd, p)
            end
            ctx.exec(rm_cmd)
        end
        for _, id in s.old_systemd_boot_ids do
            ctx.exec(efibootmgr_cmd(ctx, true, { "-b", id, "-B" }))
        end
        ctx.ok("Cleanup complete.")
        ctx.exec({ "df", "-h", "/boot" })
    else
        ctx.info("Skipped cleanup. You can run 'malm run secureboot' again anytime.")
    end
end

local function do_reenroll(ctx: malm.TaskContext, s: ProbeState)
    if not s.secure_boot then
        die(ctx, "Refusing to re-enroll TPM2 while Secure Boot is disabled.")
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
        "systemd-cryptenroll",
        "--wipe-slot=tpm2",
        "--tpm2-device=auto",
        "--tpm2-pcrs=7",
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
