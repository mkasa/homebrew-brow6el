class Brow6el < Formula
  desc "Terminal web browser with Sixel/Kitty graphics, built on CEF"
  homepage "https://github.com/mkasa/brow6el"
  url "https://github.com/mkasa/brow6el/archive/refs/tags/v0.4.0.tar.gz"
  sha256 "d43a7f6f0cd674f14f8f5b3f8c38538954616cdcf0234ebee6c2bb507ec2593d"
  license "MIT"

  depends_on "cmake" => :build
  depends_on "pkg-config" => :build
  depends_on "libsixel"
  depends_on :macos

  # The bundled CEF framework dylibs use @rpath install IDs (we normalize the
  # few that don't below). They are self-contained and loaded by explicit path,
  # so Homebrew must not rewrite their IDs to the (too-long-to-fit) opt path.
  preserve_rpath

  on_arm do
    resource "cef" do
      url "https://cef-builds.spotifycdn.com/cef_binary_148.0.8+g18e00ea+chromium-148.0.7778.96_macosarm64_beta_minimal.tar.bz2"
      sha256 "d96d8081a7c06dfdb979455f30868f9605eeb170671b542252944016914a3121"
    end
  end

  on_intel do
    resource "cef" do
      url "https://cef-builds.spotifycdn.com/cef_binary_148.0.8+g18e00ea+chromium-148.0.7778.96_macosx64_beta_minimal.tar.bz2"
      sha256 "c13c99f730cd144898523d052905e4e5686443a66a1a5f490d8d0c6f1b7bbd20"
    end
  end

  def install
    arch = Hardware::CPU.arm? ? "arm64" : "x86_64"
    cef_platform = Hardware::CPU.arm? ? "macosarm64" : "macosx64"
    cef_dirname = "cef_binary_148.0.8+g18e00ea+chromium-148.0.7778.96_#{cef_platform}_beta_minimal"

    # Stage the CEF distribution under its real (chromium-versioned) directory
    # name and symlink it to ./cef_binary, mirroring download_cef.sh. The real
    # name lets CMake glob the Chromium version out of the directory name.
    resource("cef").stage do
      (buildpath/cef_dirname).install Dir["*"]
    end
    ln_s cef_dirname, buildpath/"cef_binary"

    # Build the CEF DLL wrapper static library that brow6el links against.
    cd "cef_binary" do
      mkdir "build" do
        system "cmake", "-DCMAKE_BUILD_TYPE=Release", "-DPROJECT_ARCH=#{arch}", ".."
        system "make", "libcef_dll_wrapper", "-j#{ENV.make_jobs}"
      end
    end

    # Build brow6el.app.
    mkdir "build" do
      system "cmake", "-DCMAKE_BUILD_TYPE=Release",
                      "-DPROJECT_ARCH=#{arch}",
                      "-DBROW6EL_VERSION_OVERRIDE=#{version}",
                      ".."
      system "make", "-j#{ENV.make_jobs}"
    end

    # Install the .app bundle and a launcher that keeps the tty attached.
    prefix.install "build/brow6el.app"

    # CEF ships a few bundled dylibs (libEGL/libGLESv2/libcef_sandbox) whose
    # install IDs are relative ("./libEGL.dylib"). Homebrew's post-install
    # linkage fixer tries to rewrite these to the (too-long) opt path and fails
    # on Mach-O header padding. Chromium loads them by explicit path at runtime,
    # so give them @rpath IDs (which Homebrew leaves alone, like the already
    # @rpath'd libvk_swiftshader.dylib) and re-sign ad-hoc, since install_name_tool
    # invalidates the signature.
    libdir = prefix/"brow6el.app/Contents/Frameworks/Chromium Embedded Framework.framework/Versions/A/Libraries"
    ["libcef_sandbox.dylib", "libEGL.dylib", "libGLESv2.dylib"].each do |name|
      lib = libdir/name
      next unless lib.exist?

      system "install_name_tool", "-id", "@rpath/#{name}", lib
      system "codesign", "--force", "--sign", "-", lib
    end

    (bin/"brow6el").write <<~SH
      #!/bin/bash
      exec "#{opt_prefix}/brow6el.app/Contents/MacOS/brow6el" "$@"
    SH
    chmod 0755, bin/"brow6el"
  end

  def caveats
    <<~EOS
      brow6el renders web pages as terminal graphics, so it needs a
      Sixel- or Kitty-capable terminal (iTerm2, WezTerm, kitty, Ghostty).

      Try:
        brow6el https://example.com
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/brow6el --version")
  end
end
