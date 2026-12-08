{ lib, stdenv, fetchurl, patchelf }:
let
  version = "2.3.0";
  hashes = {
    x86_64-linux = "ff9a276e0396d4630eb2d54311bfda35bba62ca0bdb717cba520e755d1a42530";
    aarch64-linux = "5c27fa6a4d2ebda71fa1ef6dbe1a9bcccd983ca177258ab423eb58463b635751";
  };
  platform = stdenv.hostPlatform;
in
stdenv.mkDerivation {
  pname = "selkies";
  inherit version;
  src = fetchurl {
    url = "https://github.com/selkies-project/selkies/releases/download/${version}/selkies-${version}-${platform.uname.processor}-linux-gnu.tar.gz";
    sha256 = hashes.${platform.system};
  };
  nativeBuildInputs = [ patchelf ];
  dontConfigure = true;
  dontBuild = true;
  # The bundle finds its graphics libraries, modules, and helpers relative to
  # the executable. Preserve its RUNPATHs, including those used by dlopen.
  dontFixup = true;
  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -a . "$out/"
    while IFS= read -r -d "" file; do
      if patchelf --print-interpreter "$file" >/dev/null 2>&1; then
        patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} "$file"
      fi
    done < <(find "$out/bin" "$out/libexec" -type f -perm /111 -print0)
    runHook postInstall
  '';
  meta = {
    description = "Selkies remote desktop server and embedded web client";
    homepage = "https://selkies.io/";
    license = lib.licenses.mpl20;
    mainProgram = "selkies";
    platforms = builtins.attrNames hashes;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
