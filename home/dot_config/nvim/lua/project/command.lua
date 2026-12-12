-- 根据项目标记选择根目录及运行、测试命令。Node 包管理器与 Python 解释器的选择在这里集中维护。
local M = {}

local function has(root, name)
  return vim.uv.fs_stat(vim.fs.joinpath(root, name)) ~= nil
end

local function node_manager(root, declared)
  local manager = type(declared) == "string" and declared:match("^([%w-]+)@")
  if manager then return manager end
  if has(root, "pnpm-lock.yaml") then return "pnpm" end
  if has(root, "yarn.lock") then return "yarn" end
  if has(root, "bun.lock") or has(root, "bun.lockb") then return "bun" end
  return "npm"
end

local function node_command(root, task)
  local ok, manifest = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(vim.fs.joinpath(root, "package.json")), "\n"))
  end)
  if not ok or type(manifest) ~= "table" or type(manifest.scripts) ~= "table" then return end
  local scripts = manifest.scripts
  local script = scripts.dev and "dev" or (scripts.start and "start")
  if task == "test" then
    if type(scripts.test) ~= "string" or not scripts.test:find("%S") then return end
    script = "test"
  end
  if script then return { node_manager(root, manifest.packageManager), "run", script } end
end

local function python_command(root, task)
  local python = has(root, ".venv/bin/python") and vim.fs.joinpath(root, ".venv/bin/python") or "python3"
  if task == "test" then
    if python == "python3" and has(root, ".venv/bin/pytest") then
      return { vim.fs.joinpath(root, ".venv/bin/pytest") }
    end
    return { python, "-m", "pytest" }
  end
  if has(root, "__main__.py") then return { python, "." } end
  if has(root, "main.py") then return { python, "main.py" } end
end

-- 从最近一层目录确定项目根，同一目录有多个项目标记时按此顺序选择命令。
local runners = {
  { files = { "Cargo.toml" }, command = function(_, task) return { "cargo", task } end },
  { files = { "package.json" }, command = node_command },
  { files = { "go.mod" }, command = function(_, task)
    return { "go", task, task == "test" and "./..." or "." }
  end },
  { files = { "pyproject.toml", "setup.py", "requirements.txt", "pytest.ini" }, command = python_command },
}

local markers = { "Makefile", ".git" }
for _, runner in ipairs(runners) do vim.list_extend(markers, runner.files) end

function M.root(dir, fallback)
  return vim.fs.root(dir, { markers }) or fallback or dir
end

-- 只读取项目文件。未能确定入口时让调用方询问命令。
function M.resolve(root, filetype, task)
  task = task or "run"
  for _, runner in ipairs(runners) do
    for _, file in ipairs(runner.files) do
      if has(root, file) then return runner.command(root, task) end
    end
  end
  if filetype == "python" and (task == "run" or has(root, ".venv") or has(root, "tests")) then
    return python_command(root, task)
  end
end

return M
