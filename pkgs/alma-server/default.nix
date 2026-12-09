{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "alma-server";
  version = "0.4.2130";

  src = fetchurl {
    url = "https://github.com/yetone/alma-releases/releases/download/v${finalAttrs.version}/alma-server-${finalAttrs.version}-linux-x64.tar.gz";
    hash = "sha256-WpTH/AKLwHCwnp7Dq8OQxVPZK5x+W8FQmYiYoRyqc9M=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];
  # utf-8-validate 同时附带 glibc 与 musl 预编译件，NixOS 使用前者。
  autoPatchelfIgnoreMissingDeps = [ "libc.musl-x86_64.so.1" ];
  dontStrip = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    root="$out/libexec/alma-server"
    mkdir -p "$root" "$out/bin"
    cp -a ./. "$root/"
    ln -s "$root/bin/alma-server" "$out/bin/alma-server"
    runHook postInstall
  '';

  meta = {
    description = "Headless Alma server";
    homepage = "https://alma.now/docs/zh/guide/server";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "alma-server";
  };
})
