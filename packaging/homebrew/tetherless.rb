class Tetherless < Formula
  desc "Use an Android phone's mobile data on a computer as app traffic, not tethering"
  homepage "https://github.com/seeeeeeong/tetherless"
  url "@URL@"
  sha256 "@SHA256@"
  license "Apache-2.0"

  on_macos do
    on_arm do
      depends_on "sing-box"
    end

    on_intel do
      resource "sing-box" do
        url "https://github.com/SagerNet/sing-box/releases/download/v1.14.10/sing-box-1.14.10-darwin-amd64-legacy-macos-10.13.tar.gz"
        sha256 "109841f166ab98bb6da675db11e2e3dfc158138e352399a447bc9452bec44bec"
      end
    end

    resource "menu-bar-app" do
      url "@APP_URL@"
      sha256 "@APP_SHA256@"
    end
  end

  on_linux do
    depends_on "sing-box"
  end

  def install
    bin.install "cli/tetherless"
    pkgshare.install "cli/config.example"
    return unless OS.mac?

    resource("menu-bar-app").stage { (pkgshare/"Tetherless.app").install Dir["*"] }
    resource("sing-box").stage { pkgshare.install "sing-box" } if Hardware::CPU.intel?
  end

  def caveats
    <<~EOS
      Install the Tetherless app on the phone from
        https://github.com/seeeeeeong/tetherless/releases
      then run once:
        tetherless setup
      After an upgrade, update automatic mode and the menu bar icon with:
        tetherless auto
      Before uninstalling, turn automatic mode off:
        tetherless manual
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tetherless version")
  end
end
