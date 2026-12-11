import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, "..");
const srcDir = path.join(rootDir, "src");
const distDir = path.join(rootDir, "dist");
const headerPath = path.join(__dirname, "header.luau");
const outPath = path.join(distDir, "main.lua");

// Build Rojo-compatible virtual DOM tree from src/
let nextRefId = 1;
const closures = new Map(); // refId -> source string

function isScriptFile(name) {
	return (name.endsWith(".lua") || name.endsWith(".luau")) && !name.endsWith(".spec.lua") && !name.endsWith(".spec.luau");
}

function stripExt(name) {
	return name.replace(/\.(luau|lua)$/, "");
}

function buildNodeFromDir(dirPath, nodeName) {
	const entries = fs.readdirSync(dirPath, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name));
	const initEntry = entries.find((e) => e.isFile() && (e.name === "init.lua" || e.name === "init.luau"));

	const refId = nextRefId++;
	const className = initEntry ? "ModuleScript" : "Folder";

	if (initEntry) {
		const source = fs.readFileSync(path.join(dirPath, initEntry.name), "utf8");
		closures.set(refId, source);
	}

	const children = [];
	for (const entry of entries) {
		if (entry.isDirectory()) {
			children.push(buildNodeFromDir(path.join(dirPath, entry.name), entry.name));
		} else if (entry.isFile() && entry !== initEntry && isScriptFile(entry.name)) {
			const childRefId = nextRefId++;
			const source = fs.readFileSync(path.join(dirPath, entry.name), "utf8");
			closures.set(childRefId, source);
			children.push({
				refId: childRefId,
				className: "ModuleScript",
				name: stripExt(entry.name),
				children: [],
			});
		}
	}

	return {
		refId,
		className,
		name: nodeName,
		children,
	};
}

function luaQuote(str) {
	return JSON.stringify(str);
}

function serializeTreeNode(node) {
	const parts = [
		String(node.refId),
		luaQuote(node.className),
		`{${luaQuote(node.name)}}`,
	];
	if (node.children.length > 0) {
		parts.push(`{${node.children.map(serializeTreeNode).join(",")}}`);
	}
	return `{${parts.join(",")}}`;
}

function wrapClosure(refId, source) {
	const normalized = source.replace(/\r\n/g, "\n");
	return `function()local maui,script,require,getfenv,setfenv=ImportGlobals(${refId})\n${normalized}\nend`;
}

const initTemplate = "-- Will be used later for getting flattened globals\nlocal ImportGlobals\n\n-- Holds the actual DOM data\nlocal ObjectTree = ${ObjectTree}\n\n-- Holds direct closure data\nlocal ClosureBindings = ${ClosureBindings} -- [RefId] = Closure\n\n-- Set up from data\ndo\n    -- Localizing certain libraries and built-ins for runtime efficiency\n    local task, setmetatable, error, newproxy, getmetatable, next, table, unpack, coroutine, script, type, require, pcall, getfenv, setfenv, rawget= task, setmetatable, error, newproxy, getmetatable, next, table, unpack, coroutine, script, type, require, pcall, getfenv, setfenv, rawget\n\n    local table_insert = table.insert\n    local table_remove = table.remove\n\n    -- lol\n    local table_freeze = table.freeze or function(t) return t end\n\n    -- If we're not running on Roblox or Lune runtime, we won't have a task library\n    local Defer = task and task.defer or function(f, ...)\n        local Thread = coroutine.create(f)\n        coroutine.resume(Thread, ...)\n        return Thread\n    end\n\n    -- `maui.Version` compat\n    local Version = \"0.0.0-venv\"\n\n    local RefBindings = {} -- [RefId] = RealObject\n\n    local ScriptClosures = {}\n    local StoredModuleValues = {}\n    local ScriptsToRun = {}\n\n    -- maui.Shared\n    local SharedEnvironment = {}\n\n    -- We're creating 'fake' instance refs soley for traversal of the DOM for require() compatibility\n    -- It's meant to be as lazy as possible lol\n    local RefChildren = {} -- [Ref] = {ChildrenRef, ...}\n\n    -- Implemented instance methods\n    local InstanceMethods = {\n        GetChildren = function(self)\n            local Children = RefChildren[self]\n            local ReturnArray = {}\n    \n            for Child in next, Children do\n                table_insert(ReturnArray, Child)\n            end\n    \n            return ReturnArray\n        end,\n\n        -- Not implementing `recursive` arg, as it isn't needed for us here\n        FindFirstChild = function(self, name)\n            if not name then\n                error(\"Argument 1 missing or nil\", 2)\n            end\n\n            for Child in next, RefChildren[self] do\n                if Child.Name == name then\n                    return Child\n                end\n            end\n\n            return\n        end,\n\n        GetFullName = function(self)\n            local Path = self.Name\n            local ObjectPointer = self.Parent\n\n            while ObjectPointer do\n                Path = ObjectPointer.Name .. \".\" .. Path\n\n                -- Move up the DOM (parent will be nil at the end, and this while loop will stop)\n                ObjectPointer = ObjectPointer.Parent\n            end\n\n            return \"${EnvName}.\" .. Path\n        end,\n    }\n\n    -- \"Proxies\" to instance methods, with err checks etc\n    local InstanceMethodProxies = {}\n    for MethodName, Method in next, InstanceMethods do\n        InstanceMethodProxies[MethodName] = function(self, ...)\n            if not RefChildren[self] then\n                error(\"Expected ':' not '.' calling member function \" .. MethodName, 1)\n            end\n\n            return Method(self, ...)\n        end\n    end\n\n    local function CreateRef(className, name, parent)\n        -- `name` and `parent` can also be set later by the init script if they're absent\n\n        -- Extras\n        local StringValue_Value\n\n        -- Will be set to RefChildren later aswell\n        local Children = setmetatable({}, {__mode = \"k\"})\n\n        -- Err funcs\n        local function InvalidMember(member)\n            error(member .. \" is not a valid (virtual) member of \" .. className .. \" \\\"\" .. name .. \"\\\"\", 1)\n        end\n\n        local function ReadOnlyProperty(property)\n            error(\"Unable to assign (virtual) property \" .. property .. \". Property is read only\", 1)\n        end\n\n        local Ref = newproxy(true)\n        local RefMetatable = getmetatable(Ref)\n\n        RefMetatable.__index = function(_, index)\n            if index == \"ClassName\" then -- First check \"properties\"\n                return className\n            elseif index == \"Name\" then\n                return name\n            elseif index == \"Parent\" then\n                return parent\n            elseif className == \"StringValue\" and index == \"Value\" then\n                -- Supporting StringValue.Value for Rojo .txt file conv\n                return StringValue_Value\n            else -- Lastly, check \"methods\"\n                local InstanceMethod = InstanceMethodProxies[index]\n\n                if InstanceMethod then\n                    return InstanceMethod\n                end\n            end\n\n            -- Next we'll look thru child refs\n            for Child in next, Children do\n                if Child.Name == index then\n                    return Child\n                end\n            end\n\n            -- At this point, no member was found; this is the same err format as Roblox\n            InvalidMember(index)\n        end\n\n        RefMetatable.__newindex = function(_, index, value)\n            -- __newindex is only for props fyi\n            if index == \"ClassName\" then\n                ReadOnlyProperty(index)\n            elseif index == \"Name\" then\n                name = value\n            elseif index == \"Parent\" then\n                -- We'll just ignore the process if it's trying to set itself\n                if value == Ref then\n                    return\n                end\n\n                if parent ~= nil then\n                    -- Remove this ref from the CURRENT parent\n                    RefChildren[parent][Ref] = nil\n                end\n\n                parent = value\n\n                if value ~= nil then\n                    -- And NOW we're setting the new parent\n                    RefChildren[value][Ref] = true\n                end\n            elseif className == \"StringValue\" and index == \"Value\" then\n                -- Supporting StringValue.Value for Rojo .txt file conv\n                StringValue_Value = value\n            else\n                -- Same err as __index when no member is found\n                InvalidMember(index)\n            end\n        end\n\n        RefMetatable.__tostring = function()\n            return name\n        end\n\n        RefChildren[Ref] = Children\n\n        if parent ~= nil then\n            RefChildren[parent][Ref] = true\n        end\n\n        return Ref\n    end\n\n    -- Create real ref DOM from object tree\n    local function CreateRefFromObject(object, parent)\n        local RefId = object[1]\n        local ClassName = object[2]\n        local Properties = object[3]\n        local Children = object[4] -- Optional\n\n        local Name = table_remove(Properties, 1)\n\n        local Ref = CreateRef(ClassName, Name, parent) -- 3rd arg may be nil if this is from root\n        RefBindings[RefId] = Ref\n\n        if Properties then\n            for PropertyName, PropertyValue in next, Properties do\n                Ref[PropertyName] = PropertyValue\n            end\n        end\n\n        if Children then\n            for _, ChildObject in next, Children do\n                CreateRefFromObject(ChildObject, Ref)\n            end\n        end\n\n        return Ref\n    end\n\n    local RealObjectRoot = {}\n    for _, Object in next, ObjectTree do\n        table_insert(RealObjectRoot, CreateRefFromObject(Object))\n    end\n\n    -- Now we'll set script closure refs and check if they should be ran as a BaseScript\n    for RefId, Closure in next, ClosureBindings do\n        local Ref = RefBindings[RefId]\n\n        ScriptClosures[Ref] = Closure\n\n        local ClassName = Ref.ClassName\n        if ClassName == \"LocalScript\" or ClassName == \"Script\" then\n            table_insert(ScriptsToRun, Ref)\n        end\n    end\n\n    local function LoadScript(scriptRef)\n        local ScriptClassName = scriptRef.ClassName\n\n        -- First we'll check for a cached module value (packed into a tbl)\n        local StoredModuleValue = StoredModuleValues[scriptRef]\n        if StoredModuleValue and ScriptClassName == \"ModuleScript\" then\n            return unpack(StoredModuleValue)\n        end\n\n        local Closure = ScriptClosures[scriptRef]\n        if not Closure then\n            return\n        end\n\n        -- If it's a BaseScript, we'll just run it directly!\n        if ScriptClassName == \"LocalScript\" or ScriptClassName == \"Script\" then\n            Closure()\n            return\n        else\n            local ClosureReturn = {Closure()}\n            StoredModuleValues[scriptRef] = ClosureReturn\n            return unpack(ClosureReturn)\n        end\n    end\n\n    -- We'll assign the actual func from the top of this output for flattening user globals at runtime\n    -- Returns (in a tuple order): maui, script, require, getfenv, setfenv\n    function ImportGlobals(refId)\n        local ScriptRef = RefBindings[refId]\n\n        local Closure = ScriptClosures[ScriptRef]\n        if not Closure then\n            return\n        end\n\n        -- This will be set right after the other global funcs, it's for handling proper behavior when\n        -- getfenv/setfenv is called and safeenv needs to be disabled\n        local EnvHasBeenSet = false\n        local RealEnv\n        local VirtualEnv\n        local SetEnv\n\n        local Global_maui = table_freeze({\n            Version = Version,\n            Script = script, -- The actual script object for the script this is running on, not a fake ref\n            Shared = SharedEnvironment,\n\n            -- For compatibility purposes..\n            GetScript = function()\n                return script\n            end,\n            GetShared = function()\n                return SharedEnvironment\n            end,\n        })\n\n        local Global_script = ScriptRef\n\n        local function Global_require(module, ...)\n            if RefChildren[module] and module.ClassName == \"ModuleScript\" and ScriptClosures[module] then\n                return LoadScript(module)\n            end\n\n            return require(module, ...)\n        end\n\n        -- Calling these flattened getfenv/setfenv functions will disable safeenv for the WHOLE SCRIPT\n        local function Global_getfenv(stackLevel, ...)\n            -- Now we have to set the env for the other variables used here to be valid\n            if not EnvHasBeenSet then\n                SetEnv()\n            end\n\n            if type(stackLevel) == \"number\" and stackLevel >= 0 then\n                if stackLevel == 0 then\n                    return VirtualEnv\n                else\n                    -- Offset by 1 for the actual env\n                    stackLevel = stackLevel + 1\n\n                    local GetOk, FunctionEnv = pcall(getfenv, stackLevel)\n                    if GetOk and FunctionEnv == RealEnv then\n                        return VirtualEnv\n                    end\n                end\n            end\n\n            return getfenv(stackLevel, ...)\n        end\n\n        local function Global_setfenv(stackLevel, newEnv, ...)\n            if not EnvHasBeenSet then\n                SetEnv()\n            end\n\n            if type(stackLevel) == \"number\" and stackLevel >= 0 then\n                if stackLevel == 0 then\n                    return setfenv(VirtualEnv, newEnv)\n                else\n                    stackLevel = stackLevel + 1\n\n                    local GetOk, FunctionEnv = pcall(getfenv, stackLevel)\n                    if GetOk and FunctionEnv == RealEnv then\n                        return setfenv(VirtualEnv, newEnv)\n                    end\n                end\n            end\n\n            return setfenv(stackLevel, newEnv, ...)\n        end\n\n        -- From earlier, will ONLY be set if needed\n        function SetEnv()\n            RealEnv = getfenv(0)\n\n            local GlobalEnvOverride = {\n                [\"maui\"] = Global_maui,\n                [\"script\"] = Global_script,\n                [\"require\"] = Global_require,\n                [\"getfenv\"] = Global_getfenv,\n                [\"setfenv\"] = Global_setfenv,\n            }\n\n            VirtualEnv = setmetatable({}, {\n                __index = function(_, index)\n                    local IndexInVirtualEnv = rawget(VirtualEnv, index)\n                    if IndexInVirtualEnv ~= nil then\n                        return IndexInVirtualEnv\n                    end\n\n                    local IndexInGlobalEnvOverride = GlobalEnvOverride[index]\n                    if IndexInGlobalEnvOverride ~= nil then\n                        return IndexInGlobalEnvOverride\n                    end\n\n                    return RealEnv[index]\n                end\n            })\n\n            setfenv(Closure, VirtualEnv)\n            EnvHasBeenSet = true\n        end\n\n        -- Now, return flattened globals ready for direct runtime exec\n        return Global_maui, Global_script, Global_require, Global_getfenv, Global_setfenv\n    end\n\n    for _, ScriptRef in next, ScriptsToRun do\n        Defer(LoadScript, ScriptRef)\n    end\n\n    -- If there's a \"MainModule\" top-level modulescript, we'll return it from the output's closure directly\n    do\n        local MainModule\n        for _, Ref in next, RealObjectRoot do\n            if Ref.ClassName == \"ModuleScript\" and Ref.Name == \"MainModule\" then\n                MainModule = Ref\n                break\n            end\n        end\n\n        if MainModule then\n            return LoadScript(MainModule)\n        end\n    end\n\n    -- If any scripts are currently running now from task scheduler, the scope won't close until all running threads are closed\n    -- (thanks for coming to my ted talk)\nend\n";

const rootNode = buildNodeFromDir(srcDir, "MainModule");
const objectTreeLua = `{${serializeTreeNode(rootNode)}}`;

const closureEntries = [];
for (const [refId, source] of closures.entries()) {
	closureEntries.push(`[${refId}]=${wrapClosure(refId, source)}`);
}
const closureBindingsLua = `{${closureEntries.join(",")}}`;

const header = fs.existsSync(headerPath) ? fs.readFileSync(headerPath, "utf8").trimEnd() : "";

const output =
	header +
	"\n" +
	initTemplate
		.replace(/\$\{ObjectTree\}/g, () => objectTreeLua)
		.replace(/\$\{ClosureBindings\}/g, () => closureBindingsLua)
		.replace(/\$\{EnvName\}/g, () => "VirtualEnv");

fs.mkdirSync(distDir, { recursive: true });
fs.writeFileSync(outPath, output, "utf8");

console.log(`[Pluent Bundle] Built ${closures.size} modules -> ${path.relative(rootDir, outPath)} (${(Buffer.byteLength(output, "utf8") / 1024).toFixed(1)} KB)`);
