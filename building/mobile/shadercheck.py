from pathlib import Path
import re, subprocess, tempfile, sys
def run(*args,**kwargs):
 return subprocess.run(args,check=True,text=True,**kwargs)
def lib(name):
 return Path(run('haxelib','libpath',name,capture_output=True).stdout.strip())
a=(lib('openfl')/'src/openfl/utils/GLSLSourceAssembler.hx').read_text()
f=(lib('flixel')/'flixel/graphics/tile/FlxGraphicsShader.hx').read_text()
def gl(name):
 return re.search(r'@:gl'+name+r'\("(.*?)"\)',f,re.S)[1]
with tempfile.TemporaryDirectory() as tmp:
 d=Path(tmp)
 def write(s,t):
  p=d/s
  p.parent.mkdir(exist_ok=True,parents=True)
  p.write_text(t)
 write('openfl/utils/GLSLSourceAssembler.hx',a)
 write('openfl/display/Shader.hx','package openfl.display; class Shader {}')
 write('openfl/display/ShaderPrecision.hx','package openfl.display; enum ShaderPrecision { FAST; FULL; }')
 write('openfl/display/OpenGLRenderer.hx','package openfl.display; class OpenGLRenderer { public static var __complexBlendsSupported=false; public static var __drawBuffersEXT=false; public static var __drawBuffersARB=false; public static var __drawBuffersWEBGL=false; }')
 write('openfl/utils/_internal/Log.hx','package openfl.utils._internal; class Log { public static function error(s:String) { throw s; } }')
 write('lime/app/Application.hx','package lime.app; class Application { public static var current={window:{context:{type: #if mobile "opengles" #else "opengl" #end }}}; }')
 write('lime/graphics/opengl/GL.hx','package lime.graphics.opengl; class GL { public static var SHADING_LANGUAGE_VERSION=1; public static var VENDOR=2; public static function getParameter(n:Int):String return n==1 ? #if legacy "OpenGL ES GLSL ES 1.00" #elseif mobile "OpenGL ES GLSL ES 3.00" #elseif mac "4.10" #else "3.30" #end : "offscreen"; }')
 for n in ['VertexHeader','VertexBody','VertexSource','FragmentHeader','FragmentBody','FragmentSource']:
  write(n, gl(n))
 roots=[Path("assets/shaders"),Path("shader-tests")]
 for n,root in enumerate(roots):
  if not root.exists(): continue
  for inc in root.rglob("*"):
   if inc.is_file() and inc.suffix.lower() in {".frag",".vert",".glsl",".inc",".txt",".h",".fs",".vs"} and inc.resolve().is_relative_to(root.resolve()):
    write(f"headers{n}/"+inc.relative_to(root).as_posix(),inc.read_text())
 files=sorted(roots[0].rglob("*.frag"))
 files=[p for p in files if not p.stem.startswith(('editor','charter','colorPicker','characterPosGuide'))]
 extra=[Path(p) for p in sys.argv[1:]]
 for p in extra:
  if not p.is_file() or p.suffix!='.frag': raise ValueError(p)
 if not files: raise ValueError("No built-in shaders found")
 builtin=len(files)
 files.extend(extra)
 pairs=[]
 for i,p in enumerate(files):
  key=str(i)
  write(key+'.in',p.read_text())
  vert=p.with_suffix('.vert')
  if vert.is_file(): write(key+'.vin',vert.read_text())
  pairs.append((key,p))
 write('builtins',str(builtin))
 write('names','\n'.join(x[0] for x in pairs))
 write('Check.hx','''import sys.io.File;
import openfl.utils.GLSLSourceAssembler;
class LocalAssembler extends GLSLSourceAssembler {
 public var extra:Bool;
 public function new(mod:Bool) {
  super();
  extra=mod;
 }
 override function __getIncludeSource(key:String,isVertex:Bool):Null<String> {
  if (key.split("/").indexOf("..") >= 0 || key.indexOf(String.fromCharCode(92)) >= 0) return null;
  for (folder in (extra ? ["headers1/","headers0/"] : ["headers0/"])) {
   var name=folder+key;
   if(sys.FileSystem.exists(name) && !sys.FileSystem.isDirectory(name)) return File.getContent(name);
  }
  return null;
 }
}
class Check {
 static function main() {
  for (k in File.getContent("names").split("\\n")) {
   var s = new LocalAssembler(Std.parseInt(k)>=Std.parseInt(File.getContent("builtins")));
   s.vertexPragmas = ["header"=>File.getContent("VertexHeader"),"body"=>File.getContent("VertexBody")];
   s.fragmentPragmas = ["header"=>File.getContent("FragmentHeader"),"body"=>File.getContent("FragmentBody")];
   s.fragmentSource = File.getContent(k+".in");
   s.vertexSource = File.getContent(sys.FileSystem.exists(k+".vin") ? k+".vin" : "VertexSource");
   s.version = GLSLSourceAssembler.getVersionFromSource(s.fragmentSource,GLSLSourceAssembler.getVersionFromSource(s.vertexSource,GLSLSourceAssembler.getDefaultVersion()));
   File.saveContent(k+".frag",s.assembleFragmentSource());
   File.saveContent(k+".vert",s.assembleVertexSource());
  }
 }
}
''')
 failures=[]
 for target,flags,profile in [('ES 1.00',['-D','mobile','-D','legacy'],'100'),('ES 3.00',['-D','mobile'],'300 es'),('PC 3.30',[],'330 core'),('Mac 4.10',['-D','mac'],'410 core')]:
  run('haxe','-D','lime',*flags,'--run','Check',cwd=d)
  for key,p in pairs:
   if target == 'ES 1.00' and p in extra: continue
   src=(d/(key+'.frag')).read_text()
   result=subprocess.run(['glslangValidator','-l',key+'.vert',key+'.frag'],cwd=d,capture_output=True,text=True)
   if result.returncode or '/*Unknown include' in src or '/*Unknown include' in (d/(key+'.vert')).read_text():
    print(target,p,'FAIL',result.stderr,result.stdout,flush=True)
    for ext in ['.vert','.frag']:
     for line in (d/(key+ext)).read_text().splitlines():
      if '/*Unknown include' in line: print(line,flush=True)
    failures.append((target,str(p)))
   else:
    print(target,p,'OK',src.splitlines()[0],flush=True)
   if p not in extra and not src.startswith('#version '+profile+'\n'):raise ValueError(src.splitlines()[0])
 if failures:sys.exit(1)
 print(len(pairs)*3+builtin,'shader pairs passed')
