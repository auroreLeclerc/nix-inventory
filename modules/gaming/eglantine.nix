{
  pkgs,
  lib,
  eden,
  SDL2,
  sdl3,
  qt6,
  spirv-tools,
  eglantineSrc,
  name ? "eglantine",
}:

let
  zstdSrc = pkgs.fetchFromGitHub {
    owner = "facebook";
    repo = "zstd";
    rev = "33618c8";
    hash = "sha256-UP99PUq8N+fmU972Jxim4f9u//T+4hRW+wuTZzWg3uI=";
  };
  zbicSrc = pkgs.fetchFromGitHub {
    owner = "kinnay";
    repo = "zbic";
    rev = "11b08f2712264bbed731545085cbd9702096ceb7";
    hash = "sha256-pHvxa1gkUvQo6mUgmLWtj1kcu01BLdGmttZyb8ZAj/o=";
  };
  reshadeSrc = pkgs.fetchFromGitHub {
    owner = "crosire";
    repo = "reshade";
    tag = "v6.8.0";
    hash = "sha256-K6QC7CLqy8M318n9WbuqGvcRF9g9abvDD/xbr7T+nXo=";
  };
  xxhashSrc = pkgs.fetchFromGitHub {
    owner = "Cyan4973";
    repo = "xxHash";
    tag = "v0.8.3";
    hash = "sha256-h6kohM+NxvQ89R9NEXZcYBG2wPOuB4mcyPfofKrx9wQ=";
  };
  xzSrc = pkgs.fetchFromGitHub {
    owner = "tukaani-project";
    repo = "xz";
    tag = "v5.8.5";
    hash = "sha256-U9Myb4COYBFEGyBrJcl7OG6PA7keKi+5kFFKr9vIb8U=";
  };
  libarchiveSrc = pkgs.fetchFromGitHub {
    owner = "libarchive";
    repo = "libarchive";
    tag = "v3.8.11";
    hash = "sha256-jkcTcc5w2mENlQIjgpcM1fJ7r9yGEJY7X6129nVuypQ=";
  };
  httplibSrc = pkgs.fetchFromGitHub {
    owner = "yhirose";
    repo = "cpp-httplib";
    tag = "v0.46.0";
    hash = "sha256-Vzr51oo344jFNwmqdtLWxClJpuCTzmnMqXyLCz8UZj4=";
  };
in
eden.overrideAttrs (
  _: oldAttrs: {
    pname = name;
    version = "0-unstable-${eglantineSrc.shortRev or "dirty"}";
    src = eglantineSrc;

    buildInputs = (builtins.filter (p: p != SDL2) oldAttrs.buildInputs) ++ [
      sdl3
      qt6.qt5compat
      spirv-tools
    ];

    cmakeFlags = oldAttrs.cmakeFlags ++ [
      (lib.cmakeBool "ENABLE_WERROR" false)
      (lib.cmakeFeature "zstd_CUSTOM_DIR" "${zstdSrc}")
      (lib.cmakeBool "zbic_FORCE_BUNDLED" true)
      (lib.cmakeFeature "zbic_CUSTOM_DIR" "${zbicSrc}")
      (lib.cmakeBool "reshade_FORCE_BUNDLED" true)
      (lib.cmakeFeature "reshade_CUSTOM_DIR" "${reshadeSrc}")
      (lib.cmakeBool "xxhash_FORCE_BUNDLED" true)
      (lib.cmakeFeature "xxhash_CUSTOM_DIR" "${xxhashSrc}")
      (lib.cmakeBool "CPMUTIL_FORCE_SYSTEM" true)
      (lib.cmakeBool "xz_FORCE_BUNDLED" true)
      (lib.cmakeFeature "xz_CUSTOM_DIR" "${xzSrc}")
      (lib.cmakeBool "libarchive_FORCE_BUNDLED" true)
      (lib.cmakeFeature "libarchive_CUSTOM_DIR" "${libarchiveSrc}")
      (lib.cmakeBool "LibArchive_FORCE_BUNDLED" true)
      (lib.cmakeFeature "LibArchive_CUSTOM_DIR" "${libarchiveSrc}")
      (lib.cmakeBool "httplib_FORCE_BUNDLED" true)
      (lib.cmakeFeature "httplib_CUSTOM_DIR" "${httplibSrc}")
    ];

    patches = [ ];
    postInstall = "";
    postConfigure = "";
    doCheck = false;
  }
)
