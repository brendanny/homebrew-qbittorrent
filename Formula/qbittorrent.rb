class Qbittorrent < Formula
  desc "BitTorrent client with a Qt interface"
  homepage "https://www.qbittorrent.org/"
  url "https://github.com/qbittorrent/qBittorrent/archive/refs/tags/release-5.3.1.tar.gz"
  sha256 "5b97c28f890a86788288cbcdf2b1f587e4804c8383f97e0f7aa8c5f2f4e2af68"
  license "GPL-3.0-or-later"
  revision 1

  bottle do
    root_url "https://github.com/brendanny/homebrew-qbittorrent/releases/download/qbittorrent-5.3.1_1"
    sha256 arm64_golden_gate: "55e5ca676c71d08a97892edbea39dd2a489b1666a5b91f67d6ebac3a137ec0d8"
  end

  depends_on "cmake" => :build
  depends_on "llvm" => :build
  depends_on "qttools" => :build
  depends_on "qttranslations" => :build
  depends_on arch: :arm64
  depends_on "boost"
  depends_on "libtorrent-rasterbar"
  depends_on macos: :golden_gate
  depends_on "openssl@4"
  depends_on "qtbase"
  depends_on "qtsvg"

  uses_from_macos "zlib"

  def install
    ENV.llvm_clang

    # The upstream bundle expects private Qt plugins; use Homebrew's shared ones instead.
    plugins = Utils.safe_popen_read(formula_opt_bin("qtbase")/"qmake", "-query", "QT_INSTALL_PLUGINS").strip
    inreplace "dist/mac/qt.conf", "Plugins = PlugIns", "Plugins = #{plugins}"

    hardening = "-D_FORTIFY_SOURCE=3 -fstack-protector-strong -ftrivial-auto-var-init=zero"
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args,
                    "-DCMAKE_CXX_STANDARD=26",
                    "-DCMAKE_C_FLAGS_INIT=#{hardening}",
                    "-DCMAKE_CXX_FLAGS_INIT=#{hardening} -D_LIBCPP_HARDENING_MODE=_LIBCPP_HARDENING_MODE_FAST"
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
    bin.install_symlink prefix/"qbittorrent.app/Contents/MacOS/qbittorrent"
  end

  test do
    ENV["QT_QPA_PLATFORM"] = "offscreen"
    assert_equal "qBittorrent v#{version}", shell_output("#{bin}/qbittorrent --profile=profile --version").strip
  end
end
