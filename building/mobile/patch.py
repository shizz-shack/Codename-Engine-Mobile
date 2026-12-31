from pathlib import Path
import subprocess
import re

def lib(name):
    return Path(subprocess.check_output(["haxelib", "libpath", name], text=True).strip())

def edit(path, old, new):
    text = path.read_text()
    if new in text and old not in text:
        return
    if old not in text:
        raise RuntimeError(f"Unexpected version of {path.name}")
    path.write_text(text.replace(old, new))

def patch_openfl(openfl):
    root = openfl / "src/openfl"
    edit(root / "display3D/Context3D.hx", "var bgraExtension:Dynamic = bgraExtension = gl.getExtension", "var bgraExtension:Dynamic = gl.getExtension")
    edit(root / "utils/GLSLSourceAssembler.hx", r"var textureKeyword:EReg = ~/\btexture\b/g;", r"var textureKeyword:EReg = ~/\btexture\b(?!\s*\()/g;")
    shader = root / "display/Shader.hx"
    text = shader.read_text()
    if "var cnePairVersion" not in text:
        start = text.index("__glVertexSource = __glSourceAssembler.assembleSource")
        end = text.index("__glVersion = GLSLSourceAssembler.getVersionFromSource", start)
        code = text[start:end]
        if code.count("__glVersionRaw") != 2:
            raise RuntimeError("Unexpected shader interface")
        version = 'var cnePairVersion = GLSLSourceAssembler.getVersionFromSource(__glFragmentSourceRaw ?? "", GLSLSourceAssembler.getVersionFromSource(__glVertexSourceRaw ?? "", __glVersionRaw));\n\t\t'
        shader.write_text(text[:start] + version + code.replace("__glVersionRaw", "cnePairVersion") + text[end:])

def patch_lime(lime):
    android = lime / "templates/android/template"
    props = android / "gradle.properties"
    if "android.newDsl=false" not in props.read_text():
        props.write_text(props.read_text() + "\nandroid.newDsl=false\nandroid.builtInKotlin=false\n")
    app = android / "app/build.gradle"
    template = app.read_text()
    if "groovy.swing.SwingBuilder" in template:
        template = template[template.index("apply plugin:"):template.index("def getPassword(message)")]
        template = template.replace("System.setProperty('java.awt.headless','false')", "")
        template = template[:template.index("::if KEY_STORE::")] + template[template.index("buildTypes {"):]
    app.write_text(re.sub(r"(?m)^[ \t]*signingConfig signingConfigs[.]release[ \t]*$", "", template))
    project = lime / "project"
    system = project / "src/system/System.cpp"
    edit(system, "return (char *)SDL_GetPlatform();", "return SDL_strdup(SDL_GetPlatform());")
    edit(system, "result = SDL_GetAndroidExternalStoragePath();", "const char *path = SDL_GetAndroidExternalStoragePath();\n\t\t\t\tresult = path ? SDL_strdup(path) : nullptr;")
    gl = project / "src/bindings/opengl/OpenGLBindings.cpp"
    text = gl.read_text()
    if "LIME_MOBILE_CLEAR_DEPTH_PATCH" not in text:
        text, count = re.subn(r"((?:lime_gl_clear_depth|HL_NAME\s*\(hl_gl_clear_depth\))\s*\(float depth\)\s*\{\n)([ \t]*)glClearDepth ?\(depth\);", r"\1#ifdef LIME_OPENGL_GL\n\2glClearDepth (depth);\n#else\n\2glClearDepthf (depth);\n#endif", text)
        if count != 2:
            raise RuntimeError("Unrecognized depth bindings")
        text, count = re.subn(r"^([ \t]*)(glGetTexLevelParameter[fi]v\s*\(.*\);[ \t]*)$", r"\1#ifdef LIME_OPENGL_GL\n\1\2\n\1#endif", text, flags=re.M)
        if not count:
            raise RuntimeError("Unrecognized texture queries")
        gl.write_text(text + "\n#define LIME_MOBILE_CLEAR_DEPTH_PATCH\n")
    edit(project / "Build.xml", '<set name="LIME_IMGUI" value="1" if="LIME_SDL" />', '<set name="LIME_IMGUI" value="1" if="LIME_SDL" unless="android || ios || tvos" />')
    al = project / "lib/custom/openal"
    edit(al / "common/almalloc.cpp", "#if defined(MAC_OS_X_VERSION_MIN_REQUIRED) &&", "#include <TargetConditionals.h>\n#if !TARGET_OS_IPHONE && defined(MAC_OS_X_VERSION_MIN_REQUIRED) &&")
    edit(al / "include/config.h", "#if defined(__APPLE__)\n#define HAVE_PROC_PIDPATH\n#endif", "#if defined(__APPLE__)\n#include <TargetConditionals.h>\n#if !TARGET_OS_IPHONE\n#define HAVE_PROC_PIDPATH\n#endif\n#endif")
    makefile = lime / "templates/ios/template/{{app.file}}/haxe/makefile"
    makefile.write_text(makefile.read_text().replace("::CPP_BUILD_LIBRARY::", "hxcpp").replace("::CPP_CACHE_WORKAROUND::", ""))
    activity = lime / "templates/android/template/app/src/main/java/org/haxe/lime/GameActivity.java"
    if "void cneBack()" not in activity.read_text():
        edit(activity, "super.onBackPressed ();", "cneBack();")
        edit(activity, "super.onCreate (state);", """super.onCreate (state);
		if (Build.VERSION.SDK_INT >= 33) {
			getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
				android.window.OnBackInvokedDispatcher.PRIORITY_DEFAULT, () -> cneBack());
		}""")
        edit(activity, "@Override public void onBackPressed () {", """private void cneBack() {
		SDLActivity.onNativeKeyDown(KeyEvent.KEYCODE_BACK);
		SDLActivity.onNativeKeyUp(KeyEvent.KEYCODE_BACK);
	}

	@Override public boolean dispatchKeyEvent(KeyEvent event) {
		if (event.getKeyCode() != KeyEvent.KEYCODE_BACK) return super.dispatchKeyEvent(event);
		if (event.getAction() == KeyEvent.ACTION_UP && !event.isCanceled()) onBackPressed();
		return true;
	}

	@Override public void onBackPressed () {""")

if __name__ == "__main__":
    patch_lime(lib("lime"))
    patch_openfl(lib("openfl"))
