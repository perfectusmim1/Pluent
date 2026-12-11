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

// Extract the exact Maui InitScriptTemplate from build/modules/BuildCodegen.luau so runtime stays 100% identical
const codegenSrc = fs.readFileSync(path.join(__dirname, "modules", "BuildCodegen.luau"), "utf8");
const templateMatch = codegenSrc.match(/local InitScriptTemplate = \[\[\r?\n([\s\S]*?)\r?\n\]\]/);
if (!templateMatch) {
	throw new Error("Could not extract InitScriptTemplate from build/modules/BuildCodegen.luau");
}
const initTemplate = templateMatch[1];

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
