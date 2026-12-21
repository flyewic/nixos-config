--!strict
-- Programmable task overlays on top of `malm.toml`.
-- `malm.toml` applies first and `malm.luau` overlays on top.

local malm = require("@malm")
local secureboot = require("./scripts/secureboot")

malm.task("secureboot", function(t)
    t.desc("Interactive Limine + Secure Boot + TPM2 setup wizard")
    t.arg("action", {
        default = "continue",
        choices = { "continue", "status", "re-enroll" },
        desc = "continue (default), status, or re-enroll",
    })
    t.arg("host", {
        default = "",
        desc = "Optional NixOS host name override",
    })
    t.on_run(secureboot.run)
end)
