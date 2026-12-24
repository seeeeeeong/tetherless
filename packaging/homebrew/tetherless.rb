class Tetherless < Formula
  desc "Use an Android phone's mobile data on a computer as app traffic, not tethering"
  homepage "https://github.com/seeeeeeong/tetherless"
  url "@URL@"
  sha256 "@SHA256@"
  license "Apache-2.0"

  depends_on "sing-box"

  on_macos do
    resource "menu-bar-app" do
      url "@APP_URL@"
      sha256 "@APP_SHA256@"
    end
  end

  def install
    bin.install "cli/tetherless"
    pkgshare.install "cli/config.example"
    return unless OS.mac?

    resource("menu-bar-app").stage { (pkgshare/"Tetherless.app").install Dir["*"] }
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
