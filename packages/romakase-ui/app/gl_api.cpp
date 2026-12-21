#include "gl_api.hpp"

#include <SDL2/SDL.h>
#include <cstdio>

namespace rk {
namespace gl {

namespace {
bool g_is_gles = true;

template <typename Fn>
bool load_req(Fn& out, const char* name) {
    out = reinterpret_cast<Fn>(SDL_GL_GetProcAddress(name));
    if (!out) {
        std::fprintf(stderr, "romakase: missing required GL entry point: %s\n", name);
        return false;
    }
    return true;
}

template <typename Fn>
void load_opt(Fn& out, const char* name) {
    out = reinterpret_cast<Fn>(SDL_GL_GetProcAddress(name));
}
} // namespace

PFNGLACTIVETEXTUREPROC ActiveTexture = nullptr;
PFNGLATTACHSHADERPROC AttachShader = nullptr;
PFNGLBINDBUFFERPROC BindBuffer = nullptr;
PFNGLBINDFRAMEBUFFERPROC BindFramebuffer = nullptr;
PFNGLBINDRENDERBUFFERPROC BindRenderbuffer = nullptr;
PFNGLBINDSAMPLERPROC BindSampler = nullptr;
PFNGLBINDTEXTUREPROC BindTexture = nullptr;
PFNGLBINDVERTEXARRAYPROC BindVertexArray = nullptr;
PFNGLBLENDEQUATIONPROC BlendEquation = nullptr;
PFNGLBLENDFUNCSEPARATEPROC BlendFuncSeparate = nullptr;
PFNGLBUFFERDATAPROC BufferData = nullptr;
PFNGLBUFFERSUBDATAPROC BufferSubData = nullptr;
PFNGLCHECKFRAMEBUFFERSTATUSPROC CheckFramebufferStatus = nullptr;
PFNGLCLEARPROC Clear = nullptr;
PFNGLCLEARCOLORPROC ClearColor = nullptr;
PFNGLCOLORMASKPROC ColorMask = nullptr;
PFNGLCOMPILESHADERPROC CompileShader = nullptr;
PFNGLCREATEPROGRAMPROC CreateProgram = nullptr;
PFNGLCREATESHADERPROC CreateShader = nullptr;
PFNGLDELETEBUFFERSPROC DeleteBuffers = nullptr;
PFNGLDELETEFRAMEBUFFERSPROC DeleteFramebuffers = nullptr;
PFNGLDELETEPROGRAMPROC DeleteProgram = nullptr;
PFNGLDELETERENDERBUFFERSPROC DeleteRenderbuffers = nullptr;
PFNGLDELETESHADERPROC DeleteShader = nullptr;
PFNGLDELETETEXTURESPROC DeleteTextures = nullptr;
PFNGLDELETEVERTEXARRAYSPROC DeleteVertexArrays = nullptr;
PFNGLDISABLEPROC Disable = nullptr;
PFNGLDISABLEVERTEXATTRIBARRAYPROC DisableVertexAttribArray = nullptr;
PFNGLDRAWARRAYSPROC DrawArrays = nullptr;
PFNGLDRAWELEMENTSPROC DrawElements = nullptr;
PFNGLENABLEPROC Enable = nullptr;
PFNGLENABLEVERTEXATTRIBARRAYPROC EnableVertexAttribArray = nullptr;
PFNGLFINISHPROC Finish = nullptr;
PFNGLFLUSHPROC Flush = nullptr;
PFNGLFRAMEBUFFERRENDERBUFFERPROC FramebufferRenderbuffer = nullptr;
PFNGLFRAMEBUFFERTEXTURE2DPROC FramebufferTexture2D = nullptr;
PFNGLGENBUFFERSPROC GenBuffers = nullptr;
PFNGLGENFRAMEBUFFERSPROC GenFramebuffers = nullptr;
PFNGLGENRENDERBUFFERSPROC GenRenderbuffers = nullptr;
PFNGLGENTEXTURESPROC GenTextures = nullptr;
PFNGLGENVERTEXARRAYSPROC GenVertexArrays = nullptr;
PFNGLGETERRORPROC GetError = nullptr;
PFNGLGETINTEGERVPROC GetIntegerv = nullptr;
PFNGLGETPROGRAMINFOLOGPROC GetProgramInfoLog = nullptr;
PFNGLGETPROGRAMIVPROC GetProgramiv = nullptr;
PFNGLGETSHADERINFOLOGPROC GetShaderInfoLog = nullptr;
PFNGLGETSHADERIVPROC GetShaderiv = nullptr;
PFNGLGETSTRINGPROC GetString = nullptr;
PFNGLGETUNIFORMLOCATIONPROC GetUniformLocation = nullptr;
PFNGLISENABLEDPROC IsEnabled = nullptr;
PFNGLLINKPROGRAMPROC LinkProgram = nullptr;
PFNGLPIXELSTOREIPROC PixelStorei = nullptr;
PFNGLREADPIXELSPROC ReadPixels = nullptr;
PFNGLRENDERBUFFERSTORAGEPROC RenderbufferStorage = nullptr;
PFNGLSCISSORPROC Scissor = nullptr;
PFNGLSHADERSOURCEPROC ShaderSource = nullptr;
PFNGLTEXIMAGE2DPROC TexImage2D = nullptr;
PFNGLTEXPARAMETERIPROC TexParameteri = nullptr;
PFNGLTEXPARAMETERIVPROC TexParameteriv = nullptr;
PFNGLTEXSUBIMAGE2DPROC TexSubImage2D = nullptr;
PFNGLUNIFORM1FPROC Uniform1f = nullptr;
PFNGLUNIFORM1IPROC Uniform1i = nullptr;
PFNGLUNIFORM2FPROC Uniform2f = nullptr;
PFNGLUNIFORM3FPROC Uniform3f = nullptr;
PFNGLUNIFORM4FPROC Uniform4f = nullptr;
PFNGLUSEPROGRAMPROC UseProgram = nullptr;
PFNGLVERTEXATTRIBPOINTERPROC VertexAttribPointer = nullptr;
PFNGLVIEWPORTPROC Viewport = nullptr;
PFNGLPOLYGONMODEPROC PolygonMode = nullptr;

bool load(bool is_gles_ctx) {
    g_is_gles = is_gles_ctx;
    bool ok = true;
    ok &= load_req(ActiveTexture, "glActiveTexture");
    ok &= load_req(AttachShader, "glAttachShader");
    ok &= load_req(BindBuffer, "glBindBuffer");
    ok &= load_req(BindFramebuffer, "glBindFramebuffer");
    ok &= load_req(BindRenderbuffer, "glBindRenderbuffer");
    ok &= load_req(BindSampler, "glBindSampler");
    ok &= load_req(BindTexture, "glBindTexture");
    ok &= load_req(BindVertexArray, "glBindVertexArray");
    ok &= load_req(BlendEquation, "glBlendEquation");
    ok &= load_req(BlendFuncSeparate, "glBlendFuncSeparate");
    ok &= load_req(BufferData, "glBufferData");
    ok &= load_req(BufferSubData, "glBufferSubData");
    ok &= load_req(CheckFramebufferStatus, "glCheckFramebufferStatus");
    ok &= load_req(Clear, "glClear");
    ok &= load_req(ClearColor, "glClearColor");
    ok &= load_req(ColorMask, "glColorMask");
    ok &= load_req(CompileShader, "glCompileShader");
    ok &= load_req(CreateProgram, "glCreateProgram");
    ok &= load_req(CreateShader, "glCreateShader");
    ok &= load_req(DeleteBuffers, "glDeleteBuffers");
    ok &= load_req(DeleteFramebuffers, "glDeleteFramebuffers");
    ok &= load_req(DeleteProgram, "glDeleteProgram");
    ok &= load_req(DeleteRenderbuffers, "glDeleteRenderbuffers");
    ok &= load_req(DeleteShader, "glDeleteShader");
    ok &= load_req(DeleteTextures, "glDeleteTextures");
    ok &= load_req(DeleteVertexArrays, "glDeleteVertexArrays");
    ok &= load_req(Disable, "glDisable");
    ok &= load_req(DisableVertexAttribArray, "glDisableVertexAttribArray");
    ok &= load_req(DrawArrays, "glDrawArrays");
    ok &= load_req(DrawElements, "glDrawElements");
    ok &= load_req(Enable, "glEnable");
    ok &= load_req(EnableVertexAttribArray, "glEnableVertexAttribArray");
    ok &= load_req(Finish, "glFinish");
    ok &= load_req(Flush, "glFlush");
    ok &= load_req(FramebufferRenderbuffer, "glFramebufferRenderbuffer");
    ok &= load_req(FramebufferTexture2D, "glFramebufferTexture2D");
    ok &= load_req(GenBuffers, "glGenBuffers");
    ok &= load_req(GenFramebuffers, "glGenFramebuffers");
    ok &= load_req(GenRenderbuffers, "glGenRenderbuffers");
    ok &= load_req(GenTextures, "glGenTextures");
    ok &= load_req(GenVertexArrays, "glGenVertexArrays");
    ok &= load_req(GetError, "glGetError");
    ok &= load_req(GetIntegerv, "glGetIntegerv");
    ok &= load_req(GetProgramInfoLog, "glGetProgramInfoLog");
    ok &= load_req(GetProgramiv, "glGetProgramiv");
    ok &= load_req(GetShaderInfoLog, "glGetShaderInfoLog");
    ok &= load_req(GetShaderiv, "glGetShaderiv");
    ok &= load_req(GetString, "glGetString");
    ok &= load_req(GetUniformLocation, "glGetUniformLocation");
    ok &= load_req(IsEnabled, "glIsEnabled");
    ok &= load_req(LinkProgram, "glLinkProgram");
    ok &= load_req(PixelStorei, "glPixelStorei");
    ok &= load_req(ReadPixels, "glReadPixels");
    ok &= load_req(RenderbufferStorage, "glRenderbufferStorage");
    ok &= load_req(Scissor, "glScissor");
    ok &= load_req(ShaderSource, "glShaderSource");
    ok &= load_req(TexImage2D, "glTexImage2D");
    ok &= load_req(TexParameteri, "glTexParameteri");
    ok &= load_req(TexParameteriv, "glTexParameteriv");
    ok &= load_req(TexSubImage2D, "glTexSubImage2D");
    ok &= load_req(Uniform1f, "glUniform1f");
    ok &= load_req(Uniform1i, "glUniform1i");
    ok &= load_req(Uniform2f, "glUniform2f");
    ok &= load_req(Uniform3f, "glUniform3f");
    ok &= load_req(Uniform4f, "glUniform4f");
    ok &= load_req(UseProgram, "glUseProgram");
    ok &= load_req(VertexAttribPointer, "glVertexAttribPointer");
    ok &= load_req(Viewport, "glViewport");

    if (!g_is_gles) {
        load_opt(PolygonMode, "glPolygonMode");
    } else {
        PolygonMode = nullptr;
    }
    return ok;
}

bool is_gles() {
    return g_is_gles;
}

const char* shader_header() {
    return g_is_gles
        ? "#version 300 es\nprecision highp float;\n"
        : "#version 330 core\n";
}

} // namespace gl
} // namespace rk
