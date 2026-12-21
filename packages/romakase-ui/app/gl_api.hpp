#pragma once

// Dual-profile OpenGL ES 3.0 + OpenGL 3.3 Core runtime loader via SDL_GL_GetProcAddress.
// Avoids linking directly against libGLESv2 or libGL so the same binary can safely create
// GLES 3.0 contexts (romakase-ui, software cores, H700 Panfrost, WebGL2) and OpenGL 3.3 Core
// contexts (x86_64 hardware-rendered N64 / PSX libretro cores) with zero GLVND dispatch conflicts.

#ifndef GL_GLES_PROTOTYPES
#define GL_GLES_PROTOTYPES 0
#endif
#include <GLES3/gl3.h>

// Desktop OpenGL 3.3 Core constants/types not present in GLES3 headers.
#ifndef GL_POLYGON_MODE
#define GL_POLYGON_MODE 0x0B40
#endif
#ifndef GL_FRONT_AND_BACK
#define GL_FRONT_AND_BACK 0x0408
#endif
#ifndef GL_FILL
#define GL_FILL 0x1B02
#endif
#ifndef GL_TEXTURE_SWIZZLE_RGBA
#define GL_TEXTURE_SWIZZLE_RGBA 0x8E46
#endif
#ifndef GL_BGRA_EXT
#define GL_BGRA_EXT 0x80E1
#endif

typedef void (GL_APIENTRYP PFNGLPOLYGONMODEPROC) (GLenum face, GLenum mode);

namespace rk {
namespace gl {

// Loads all required GL function pointers for the currently bound SDL GL context.
// Returns false if any required core entry point is missing.
bool load(bool is_gles);
bool is_gles();
const char* shader_header();

extern PFNGLACTIVETEXTUREPROC ActiveTexture;
extern PFNGLATTACHSHADERPROC AttachShader;
extern PFNGLBINDBUFFERPROC BindBuffer;
extern PFNGLBINDFRAMEBUFFERPROC BindFramebuffer;
extern PFNGLBINDRENDERBUFFERPROC BindRenderbuffer;
extern PFNGLBINDSAMPLERPROC BindSampler;
extern PFNGLBINDTEXTUREPROC BindTexture;
extern PFNGLBINDVERTEXARRAYPROC BindVertexArray;
extern PFNGLBLENDEQUATIONPROC BlendEquation;
extern PFNGLBLENDFUNCSEPARATEPROC BlendFuncSeparate;
extern PFNGLBUFFERDATAPROC BufferData;
extern PFNGLBUFFERSUBDATAPROC BufferSubData;
extern PFNGLCHECKFRAMEBUFFERSTATUSPROC CheckFramebufferStatus;
extern PFNGLCLEARPROC Clear;
extern PFNGLCLEARCOLORPROC ClearColor;
extern PFNGLCOLORMASKPROC ColorMask;
extern PFNGLCOMPILESHADERPROC CompileShader;
extern PFNGLCREATEPROGRAMPROC CreateProgram;
extern PFNGLCREATESHADERPROC CreateShader;
extern PFNGLDELETEBUFFERSPROC DeleteBuffers;
extern PFNGLDELETEFRAMEBUFFERSPROC DeleteFramebuffers;
extern PFNGLDELETEPROGRAMPROC DeleteProgram;
extern PFNGLDELETERENDERBUFFERSPROC DeleteRenderbuffers;
extern PFNGLDELETESHADERPROC DeleteShader;
extern PFNGLDELETETEXTURESPROC DeleteTextures;
extern PFNGLDELETEVERTEXARRAYSPROC DeleteVertexArrays;
extern PFNGLDISABLEPROC Disable;
extern PFNGLDISABLEVERTEXATTRIBARRAYPROC DisableVertexAttribArray;
extern PFNGLDRAWARRAYSPROC DrawArrays;
extern PFNGLDRAWELEMENTSPROC DrawElements;
extern PFNGLENABLEPROC Enable;
extern PFNGLENABLEVERTEXATTRIBARRAYPROC EnableVertexAttribArray;
extern PFNGLFINISHPROC Finish;
extern PFNGLFLUSHPROC Flush;
extern PFNGLFRAMEBUFFERRENDERBUFFERPROC FramebufferRenderbuffer;
extern PFNGLFRAMEBUFFERTEXTURE2DPROC FramebufferTexture2D;
extern PFNGLGENBUFFERSPROC GenBuffers;
extern PFNGLGENFRAMEBUFFERSPROC GenFramebuffers;
extern PFNGLGENRENDERBUFFERSPROC GenRenderbuffers;
extern PFNGLGENTEXTURESPROC GenTextures;
extern PFNGLGENVERTEXARRAYSPROC GenVertexArrays;
extern PFNGLGETERRORPROC GetError;
extern PFNGLGETINTEGERVPROC GetIntegerv;
extern PFNGLGETPROGRAMINFOLOGPROC GetProgramInfoLog;
extern PFNGLGETPROGRAMIVPROC GetProgramiv;
extern PFNGLGETSHADERINFOLOGPROC GetShaderInfoLog;
extern PFNGLGETSHADERIVPROC GetShaderiv;
extern PFNGLGETSTRINGPROC GetString;
extern PFNGLGETUNIFORMLOCATIONPROC GetUniformLocation;
extern PFNGLISENABLEDPROC IsEnabled;
extern PFNGLLINKPROGRAMPROC LinkProgram;
extern PFNGLPIXELSTOREIPROC PixelStorei;
extern PFNGLREADPIXELSPROC ReadPixels;
extern PFNGLRENDERBUFFERSTORAGEPROC RenderbufferStorage;
extern PFNGLSCISSORPROC Scissor;
extern PFNGLSHADERSOURCEPROC ShaderSource;
extern PFNGLTEXIMAGE2DPROC TexImage2D;
extern PFNGLTEXPARAMETERIPROC TexParameteri;
extern PFNGLTEXPARAMETERIVPROC TexParameteriv;
extern PFNGLTEXSUBIMAGE2DPROC TexSubImage2D;
extern PFNGLUNIFORM1FPROC Uniform1f;
extern PFNGLUNIFORM1IPROC Uniform1i;
extern PFNGLUNIFORM2FPROC Uniform2f;
extern PFNGLUNIFORM3FPROC Uniform3f;
extern PFNGLUNIFORM4FPROC Uniform4f;
extern PFNGLUSEPROGRAMPROC UseProgram;
extern PFNGLVERTEXATTRIBPOINTERPROC VertexAttribPointer;
extern PFNGLVIEWPORTPROC Viewport;

// Optional desktop GL only (nullptr on GLES)
extern PFNGLPOLYGONMODEPROC PolygonMode;

} // namespace gl
} // namespace rk

#define glActiveTexture          rk::gl::ActiveTexture
#define glAttachShader           rk::gl::AttachShader
#define glBindBuffer             rk::gl::BindBuffer
#define glBindFramebuffer        rk::gl::BindFramebuffer
#define glBindRenderbuffer       rk::gl::BindRenderbuffer
#define glBindSampler            rk::gl::BindSampler
#define glBindTexture            rk::gl::BindTexture
#define glBindVertexArray        rk::gl::BindVertexArray
#define glBlendEquation          rk::gl::BlendEquation
#define glBlendFuncSeparate      rk::gl::BlendFuncSeparate
#define glBufferData             rk::gl::BufferData
#define glBufferSubData          rk::gl::BufferSubData
#define glCheckFramebufferStatus rk::gl::CheckFramebufferStatus
#define glClear                  rk::gl::Clear
#define glClearColor             rk::gl::ClearColor
#define glColorMask              rk::gl::ColorMask
#define glCompileShader          rk::gl::CompileShader
#define glCreateProgram          rk::gl::CreateProgram
#define glCreateShader           rk::gl::CreateShader
#define glDeleteBuffers          rk::gl::DeleteBuffers
#define glDeleteFramebuffers     rk::gl::DeleteFramebuffers
#define glDeleteProgram          rk::gl::DeleteProgram
#define glDeleteRenderbuffers    rk::gl::DeleteRenderbuffers
#define glDeleteShader           rk::gl::DeleteShader
#define glDeleteTextures         rk::gl::DeleteTextures
#define glDeleteVertexArrays     rk::gl::DeleteVertexArrays
#define glDisable                rk::gl::Disable
#define glDisableVertexAttribArray rk::gl::DisableVertexAttribArray
#define glDrawArrays             rk::gl::DrawArrays
#define glDrawElements           rk::gl::DrawElements
#define glEnable                 rk::gl::Enable
#define glEnableVertexAttribArray rk::gl::EnableVertexAttribArray
#define glFinish                 rk::gl::Finish
#define glFlush                  rk::gl::Flush
#define glFramebufferRenderbuffer rk::gl::FramebufferRenderbuffer
#define glFramebufferTexture2D   rk::gl::FramebufferTexture2D
#define glGenBuffers             rk::gl::GenBuffers
#define glGenFramebuffers        rk::gl::GenFramebuffers
#define glGenRenderbuffers       rk::gl::GenRenderbuffers
#define glGenTextures            rk::gl::GenTextures
#define glGenVertexArrays        rk::gl::GenVertexArrays
#define glGetError               rk::gl::GetError
#define glGetIntegerv            rk::gl::GetIntegerv
#define glGetProgramInfoLog      rk::gl::GetProgramInfoLog
#define glGetProgramiv           rk::gl::GetProgramiv
#define glGetShaderInfoLog       rk::gl::GetShaderInfoLog
#define glGetShaderiv            rk::gl::GetShaderiv
#define glGetString              rk::gl::GetString
#define glGetUniformLocation     rk::gl::GetUniformLocation
#define glIsEnabled              rk::gl::IsEnabled
#define glLinkProgram            rk::gl::LinkProgram
#define glPixelStorei            rk::gl::PixelStorei
#define glReadPixels             rk::gl::ReadPixels
#define glRenderbufferStorage    rk::gl::RenderbufferStorage
#define glScissor                rk::gl::Scissor
#define glShaderSource           rk::gl::ShaderSource
#define glTexImage2D             rk::gl::TexImage2D
#define glTexParameteri          rk::gl::TexParameteri
#define glTexParameteriv         rk::gl::TexParameteriv
#define glTexSubImage2D          rk::gl::TexSubImage2D
#define glUniform1f              rk::gl::Uniform1f
#define glUniform1i              rk::gl::Uniform1i
#define glUniform2f              rk::gl::Uniform2f
#define glUniform3f              rk::gl::Uniform3f
#define glUniform4f              rk::gl::Uniform4f
#define glUseProgram             rk::gl::UseProgram
#define glVertexAttribPointer    rk::gl::VertexAttribPointer
#define glViewport               rk::gl::Viewport
#define glPolygonMode            rk::gl::PolygonMode
