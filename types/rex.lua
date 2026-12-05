---@meta

---@class RexMatch
---@field any userdata
---@field uuid userdata|fun(opts?: table): userdata
---@field id userdata|fun(opts?: table): userdata
---@field name userdata|fun(opts?: table): userdata
---@field under fun(dir: string): userdata

---@class RexUI
---@field input fun(opts: table): string?, string?
---@field pick fun(opts: table): any, string?

---@class RexBlock
---@field call fun(creator: string, method: string, args?: table): table?, string?

---@class RexExecResult
---@field code integer
---@field signal? string
---@field stdout string
---@field stderr string
---@field timed_out boolean
---@field ok boolean

---@class RexGlobal
---@field set fun(key: string, value: any)
---@field action fun(spec: table)
---@field bind fun(key: string, action: string|function, args?: table)
---@field exec fun(argv: string[], opts?: table): RexExecResult?, string?
---@field log fun(level_or_msg: string, msg?: string)
---@field match RexMatch
---@field ui RexUI
---@field block RexBlock

---@type RexGlobal
rex = rex

---@class AmberPluginContext
---@field name? string
---@field dir? string
---@field module_dir? string
---@field commit? string
---@field data_dir? string
