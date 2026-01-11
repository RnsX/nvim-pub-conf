-- File: lua/ue_classgen.lua
--
-- Usage (init.lua):
--   require("ue_classgen").setup()
--
-- <leader>m opens a square floating menu:
--   - Navigate with j/k (also supports J/K)
--   - <Enter> selects an item, then prompts for a "Base Name" (WITHOUT UE prefix)
--   - Generates .h and .cpp in current working directory
--   - Enforces UE naming prefixes:
--       Actor / Character / Pawn -> A
--       ActorComponent / UObject / UClass / UWorldSubsystem -> U
--       UStruct -> F
--       UEnum -> E
--       UInterface/Interface -> U + I pair (U<Base> and I<Base>)
--
-- Indentation:
--   - Generated C++ code uses literal TAB characters for indentation, suitable for tabstop=4.

local M = {}

local items = {
	{ label = "Actor", kind = "actor" },
	{ label = "Actor Component", kind = "actor_component" },
	{ label = "UObject", kind = "uobject" },
	{ label = "UClass (UObject-derived, UCLASS)", kind = "uclass" },
	{ label = "UStruct", kind = "ustruct" },
	{ label = "UWorldSubsystem", kind = "world_subsystem" },
	{ label = "Character", kind = "character" },
	{ label = "Pawn", kind = "pawn" },
	{ label = "UInterface / Interface", kind = "interface" },
	{ label = "UEnum", kind = "uenum" },
}

local state = { win = nil, buf = nil, idx = 1 }

local function valid()
	return state.win and vim.api.nvim_win_is_valid(state.win)
		and state.buf and vim.api.nvim_buf_is_valid(state.buf)
end

local function close_menu()
	if state.win and vim.api.nvim_win_is_valid(state.win) then
		pcall(vim.api.nvim_win_close, state.win, true)
	end
	state.win, state.buf, state.idx = nil, nil, 1
end

local function render()
	if not valid() then
		return
	end
	local lines = { "Unreal Class Template:", "" }
	for i, it in ipairs(items) do
		if i == state.idx then
			table.insert(lines, "  > " .. it.label)
		else
			table.insert(lines, "    " .. it.label)
		end
	end
	table.insert(lines, "")
	table.insert(lines, "j/k to move, <Enter> to select, q to quit")

	vim.api.nvim_buf_set_option(state.buf, "modifiable", true)
	vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
	vim.api.nvim_buf_set_option(state.buf, "modifiable", false)
end

local function move(delta)
	if not valid() then
		return
	end
	local n = #items
	state.idx = ((state.idx - 1 + delta) % n) + 1
	render()
end

local function trim(s)
	return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function to_identifier(s)
	-- Make a safe-ish C++ identifier from user input
	s = trim(s)
	s = s:gsub("%s+", "") -- remove spaces
	s = s:gsub("[^%w_]", "_") -- non-alnum -> _
	s = s:gsub("_+", "_")
	-- Ensure starts with letter or underscore
	if s:match("^[0-9]") then
		s = "_" .. s
	end
	return s
end

local function strip_prefix_if_present(base, prefixes)
	-- If user typed UE prefix already, strip it (avoid AAThing, UUThing, etc.)
	if base == "" then
		return base
	end
	for _, p in ipairs(prefixes) do
		if base:sub(1, #p) == p and base:sub(#p + 1, #p + 1):match("[%u_]") then
			return base:sub(#p + 1)
		end
	end
	return base
end

local function write_file(path, content)
	local f, err = io.open(path, "w")
	if not f then
		return false, err
	end
	f:write(content)
	f:close()
	return true
end

local function notify_err(msg)
	vim.notify(msg, vim.log.levels.ERROR)
end

local function notify_ok(msg)
	vim.notify(msg, vim.log.levels.INFO)
end

-- ===== Templates (TAB-indented C++) =====

local function tpl_actor(classname)
	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"#include \"GameFramework/Actor.h\"",
		"",
		"UCLASS()",
		"class " .. classname .. " : public AActor",
		"{",
		"\tGENERATED_BODY()",
		"",
		"public:",
		"\t" .. classname .. "();",
		"",
		"protected:",
		"\tvirtual void BeginPlay() override;",
		"",
		"public:",
		"\tvirtual void Tick(float DeltaTime) override;",
		"};",
		"",
	}, "\n")

	local cpp = table.concat({
		"#include \"" .. classname .. ".h\"",
		"",
		classname .. "::" .. classname .. "()",
		"{",
		"\tPrimaryActorTick.bCanEverTick = true;",
		"}",
		"",
		"void " .. classname .. "::BeginPlay()",
		"{",
		"\tSuper::BeginPlay();",
		"}",
		"",
		"void " .. classname .. "::Tick(float DeltaTime)",
		"{",
		"\tSuper::Tick(DeltaTime);",
		"}",
		"",
	}, "\n")

	return h, cpp
end

local function tpl_character(classname)
	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"#include \"GameFramework/Character.h\"",
		"",
		"UCLASS()",
		"class " .. classname .. " : public ACharacter",
		"{",
		"\tGENERATED_BODY()",
		"",
		"public:",
		"\t" .. classname .. "();",
		"",
		"protected:",
		"\tvirtual void BeginPlay() override;",
		"",
		"public:",
		"\tvirtual void Tick(float DeltaTime) override;",
		"};",
		"",
	}, "\n")

	local cpp = table.concat({
		"#include \"" .. classname .. ".h\"",
		"",
		classname .. "::" .. classname .. "()",
		"{",
		"\tPrimaryActorTick.bCanEverTick = true;",
		"}",
		"",
		"void " .. classname .. "::BeginPlay()",
		"{",
		"\tSuper::BeginPlay();",
		"}",
		"",
		"void " .. classname .. "::Tick(float DeltaTime)",
		"{",
		"\tSuper::Tick(DeltaTime);",
		"}",
		"",
	}, "\n")

	return h, cpp
end

local function tpl_pawn(classname)
	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"#include \"GameFramework/Pawn.h\"",
		"",
		"UCLASS()",
		"class " .. classname .. " : public APawn",
		"{",
		"\tGENERATED_BODY()",
		"",
		"public:",
		"\t" .. classname .. "();",
		"",
		"protected:",
		"\tvirtual void BeginPlay() override;",
		"",
		"public:",
		"\tvirtual void Tick(float DeltaTime) override;",
		"};",
		"",
	}, "\n")

	local cpp = table.concat({
		"#include \"" .. classname .. ".h\"",
		"",
		classname .. "::" .. classname .. "()",
		"{",
		"\tPrimaryActorTick.bCanEverTick = true;",
		"}",
		"",
		"void " .. classname .. "::BeginPlay()",
		"{",
		"\tSuper::BeginPlay();",
		"}",
		"",
		"void " .. classname .. "::Tick(float DeltaTime)",
		"{",
		"\tSuper::Tick(DeltaTime);",
		"}",
		"",
	}, "\n")

	return h, cpp
end

local function tpl_actor_component(classname)
	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"#include \"Components/ActorComponent.h\"",
		"",
		"UCLASS(ClassGroup=(Custom), meta=(BlueprintSpawnableComponent))",
		"class " .. classname .. " : public UActorComponent",
		"{",
		"\tGENERATED_BODY()",
		"",
		"public:",
		"\t" .. classname .. "();",
		"",
		"protected:",
		"\tvirtual void BeginPlay() override;",
		"",
		"public:",
		"\tvirtual void TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;",
		"};",
		"",
	}, "\n")

	local cpp = table.concat({
		"#include \"" .. classname .. ".h\"",
		"",
		classname .. "::" .. classname .. "()",
		"{",
		"\tPrimaryComponentTick.bCanEverTick = true;",
		"}",
		"",
		"void " .. classname .. "::BeginPlay()",
		"{",
		"\tSuper::BeginPlay();",
		"}",
		"",
		"void " .. classname .. "::TickComponent(float DeltaTime, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)",
		"{",
		"\tSuper::TickComponent(DeltaTime, TickType, ThisTickFunction);",
		"}",
		"",
	}, "\n")

	return h, cpp
end

local function tpl_uobject(classname)
	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"#include \"UObject/Object.h\"",
		"",
		"UCLASS()",
		"class " .. classname .. " : public UObject",
		"{",
		"\tGENERATED_BODY()",
		"",
		"public:",
		"\t" .. classname .. "(const FObjectInitializer& ObjectInitializer);",
		"};",
		"",
	}, "\n")

	local cpp = table.concat({
		"#include \"" .. classname .. ".h\"",
		"",
		classname .. "::" .. classname .. "(const FObjectInitializer& ObjectInitializer)",
		"\t: Super(ObjectInitializer)",
		"{",
		"}",
		"",
	}, "\n")

	return h, cpp
end

local function tpl_uclass(classname)
	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"#include \"UObject/Object.h\"",
		"",
		"UCLASS(Blueprintable)",
		"class " .. classname .. " : public UObject",
		"{",
		"\tGENERATED_BODY()",
		"",
		"public:",
		"\t" .. classname .. "(const FObjectInitializer& ObjectInitializer);",
		"};",
		"",
	}, "\n")

	local cpp = table.concat({
		"#include \"" .. classname .. ".h\"",
		"",
		classname .. "::" .. classname .. "(const FObjectInitializer& ObjectInitializer)",
		"\t: Super(ObjectInitializer)",
		"{",
		"}",
		"",
	}, "\n")

	return h, cpp
end

local function tpl_ustruct(structname)
	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"",
		"USTRUCT(BlueprintType)",
		"struct " .. structname,
		"{",
		"\tGENERATED_BODY()",
		"",
		"public:",
		"\t" .. structname .. "()",
		"\t{",
		"\t}",
		"};",
		"",
	}, "\n")

	-- UStructs typically need no .cpp; generated for consistency
	local cpp = table.concat({
		"#include \"" .. structname .. ".h\"",
		"",
		"// Intentionally left minimal. Add non-inline methods here if needed.",
		"",
	}, "\n")

	return h, cpp
end

local function tpl_world_subsystem(classname)
	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"#include \"Subsystems/WorldSubsystem.h\"",
		"#include \"Subsystems/SubsystemCollection.h\"",
		"",
		"UCLASS()",
		"class " .. classname .. " : public UWorldSubsystem",
		"{",
		"\tGENERATED_BODY()",
		"",
		"public:",
		"\tvirtual void Initialize(FSubsystemCollectionBase& Collection) override;",
		"\tvirtual void Deinitialize() override;",
		"};",
		"",
	}, "\n")

	local cpp = table.concat({
		"#include \"" .. classname .. ".h\"",
		"",
		"void " .. classname .. "::Initialize(FSubsystemCollectionBase& Collection)",
		"{",
		"\tSuper::Initialize(Collection);",
		"}",
		"",
		"void " .. classname .. "::Deinitialize()",
		"{",
		"\tSuper::Deinitialize();",
		"}",
		"",
	}, "\n")

	return h, cpp
end

local function tpl_interface(base_name)
	local uname = "U" .. base_name
	local iname = "I" .. base_name

	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"#include \"UObject/Interface.h\"",
		"",
		"UINTERFACE(Blueprintable)",
		"class " .. uname .. " : public UInterface",
		"{",
		"\tGENERATED_BODY()",
		"};",
		"",
		"class " .. iname,
		"{",
		"\tGENERATED_BODY()",
		"",
		"public:",
		"\t// Example BlueprintNativeEvent function. Implement in C++ via DoSomething_Implementation().",
		"\tUFUNCTION(BlueprintNativeEvent, BlueprintCallable, Category=\"Interface\")",
		"\tvoid DoSomething();",
		"",
		"\tvirtual void DoSomething_Implementation();",
		"};",
		"",
	}, "\n")

	local cpp = table.concat({
		"#include \"" .. base_name .. ".h\"",
		"",
		"void " .. iname .. "::DoSomething_Implementation()",
		"{",
		"}",
		"",
	}, "\n")

	return h, cpp, uname, iname
end

local function tpl_uenum(enumname)
	local h = table.concat({
		"#pragma once",
		"",
		"#include \"CoreMinimal.h\"",
		"",
		"UENUM(BlueprintType)",
		"enum class " .. enumname .. " : uint8",
		"{",
		"\tValue1 UMETA(DisplayName=\"Value1\"),",
		"\tValue2 UMETA(DisplayName=\"Value2\"),",
		"};",
		"",
	}, "\n")

	local cpp = table.concat({
		"#include \"" .. enumname .. ".h\"",
		"",
		"// Enums typically require no .cpp. Kept for consistency with the generator.",
		"",
	}, "\n")

	return h, cpp
end

-- ===== Generation orchestration =====

local function choose_prefix(kind)
	if kind == "actor" or kind == "character" or kind == "pawn" then
		return "A"
	end
	if kind == "actor_component" or kind == "uobject" or kind == "uclass" or kind == "world_subsystem" then
		return "U"
	end
	if kind == "ustruct" then
		return "F"
	end
	if kind == "uenum" then
		return "E"
	end
	return ""
end

local function prompt_base_name(kind)
	local raw = vim.fn.input("Base Name (no UE prefix): ")
	raw = to_identifier(raw)

	if kind == "interface" then
		raw = strip_prefix_if_present(raw, { "U", "I" })
	else
		raw = strip_prefix_if_present(raw, { "A", "U", "F", "E", "I" })
	end

	raw = to_identifier(raw)
	if raw == "" then
		vim.notify("Base Name is empty. Aborting.", vim.log.levels.WARN)
		return nil
	end
	return raw
end

local function generate_for(kind)
	close_menu()

	local base = prompt_base_name(kind)
	if not base then
		return
	end

	local cwd = vim.fn.getcwd()

	local h_content, cpp_content
	local h_path, cpp_path

	if kind == "interface" then
		-- File name is base name for interfaces (contains U<Base> + I<Base>)
		h_content, cpp_content = tpl_interface(base)
		h_path = cwd .. "/" .. base .. ".h"
		cpp_path = cwd .. "/" .. base .. ".cpp"
	else
		local prefix = choose_prefix(kind)
		local name = prefix .. base

		if kind == "actor" then
			h_content, cpp_content = tpl_actor(name)
		elseif kind == "character" then
			h_content, cpp_content = tpl_character(name)
		elseif kind == "pawn" then
			h_content, cpp_content = tpl_pawn(name)
		elseif kind == "actor_component" then
			h_content, cpp_content = tpl_actor_component(name)
		elseif kind == "uobject" then
			h_content, cpp_content = tpl_uobject(name)
		elseif kind == "uclass" then
			h_content, cpp_content = tpl_uclass(name)
		elseif kind == "ustruct" then
			h_content, cpp_content = tpl_ustruct(name)
		elseif kind == "world_subsystem" then
			h_content, cpp_content = tpl_world_subsystem(name)
		elseif kind == "uenum" then
			h_content, cpp_content = tpl_uenum(name)
		else
			notify_err("Unknown kind: " .. tostring(kind))
			return
		end

		h_path = cwd .. "/" .. name .. ".h"
		cpp_path = cwd .. "/" .. name .. ".cpp"
	end

	local ok_h, err_h = write_file(h_path, h_content)
	if not ok_h then
		notify_err("Failed to write header: " .. tostring(err_h))
		return
	end

	local ok_cpp, err_cpp = write_file(cpp_path, cpp_content)
	if not ok_cpp then
		notify_err("Failed to write cpp: " .. tostring(err_cpp))
		return
	end

	notify_ok("Generated:\n- " .. h_path .. "\n- " .. cpp_path)
end

local function select_current()
	if not valid() then
		return
	end
	generate_for(items[state.idx].kind)
end

function M.open_menu()
	if state.win and vim.api.nvim_win_is_valid(state.win) then
		vim.api.nvim_set_current_win(state.win)
		return
	end

	state.buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_option(state.buf, "buftype", "nofile")
	vim.api.nvim_buf_set_option(state.buf, "bufhidden", "wipe")
	vim.api.nvim_buf_set_option(state.buf, "swapfile", false)
	vim.api.nvim_buf_set_option(state.buf, "modifiable", false)

	local size = math.floor(math.min(vim.o.columns, vim.o.lines) * 0.55)
	size = math.max(14, math.min(size, 34))
	local row = math.floor((vim.o.lines - size) / 2 - 1)
	local col = math.floor((vim.o.columns - size) / 2)

	state.win = vim.api.nvim_open_win(state.buf, true, {
		relative = "editor",
		row = row,
		col = col,
		width = 70,
		height = size,
		style = "minimal",
		border = "single",
	})

	local function map(lhs, rhs)
		vim.keymap.set("n", lhs, rhs, { buffer = state.buf, nowait = true, silent = true })
	end

	map("j", function()
		move(1)
	end)
	map("k", function()
		move(-1)
	end)
	map("J", function()
		move(1)
	end)
	map("K", function()
		move(-1)
	end)

	map("<CR>", select_current)
	map("q", close_menu)
	map("<Esc>", close_menu)

	state.idx = 1
	render()
end

function M.setup()
	vim.keymap.set("n", "<leader>m", function()
		M.open_menu()
	end, { silent = true, desc = "UE ClassGen: open template menu" })
end

return M

