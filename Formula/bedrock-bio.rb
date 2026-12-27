class BedrockBio < Formula
  desc "Query Bedrock Bio Open tables with local DuckDB"
  homepage "https://bedrock.bio"
  url "https://github.com/bedrock-bio/bb3.git", tag: "v3.0.0"
  license all_of: ["GPL-3.0-or-later", "MIT"]

  depends_on "rust" => :build

  on_macos do
    depends_on arch: :arm64

    resource "duckdb" do
      url "https://github.com/duckdb/duckdb/releases/download/v2.0.1/duckdb-shared-libs-osx-arm64.tar.gz"
      sha256 "d71e4800350f1135bc3f80a2e5cbcc01e199ca03759edf5a376db308b514b341"
    end
  end

  on_linux do
    depends_on arch: :x86_64

    resource "duckdb" do
      url "https://github.com/duckdb/duckdb/releases/download/v2.0.1/duckdb-shared-libs-linux-amd64.tar.gz"
      sha256 "e25502612fed533a243b61f23a2a574daad030e7e88906222a5f0ab30d06769e"
    end
  end

  def install
    resource("duckdb").stage do
      libexec.install "libduckdb.#{OS.mac? ? "dylib" : "so"}"
    end
    ENV["DUCKDB_LIB_DIR"] = libexec
    system "cargo", "rustc", "--locked", "--release", "-p", "bedrock-bio-cli",
           "--", "-C", "link-arg=-Wl,-rpath,#{libexec}"
    bin.install "target/release/bb"
    doc.install "packaging/LICENSE.duckdb"
  end

  test do
    assert_equal "bb #{version}", shell_output("#{bin}/bb --version").strip
  end
end
