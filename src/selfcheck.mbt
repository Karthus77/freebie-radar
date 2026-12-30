///|
/// Self-check (the MoonStart idea folded into Freebie Radar):
/// one command verifies that this repository has everything the
/// MoonBit hackathon acceptance review looks for — README, license,
/// runnable example and tests — before the author submits.

///|
pub struct Check {
  name : String
  passed : Bool
  detail : String
}

///|
/// Files a submission-ready repository must contain, as
/// (relative path, what it is for) pairs.

///|
pub fn required_files() -> Array[(String, String)] {
  [
    ("README.mbt.md", "项目说明"),
    ("README.md", "GitHub 首页说明"),
    ("LICENSE", "开源许可证"),
    ("moon.mod", "模块定义"),
    ("src/moon.pkg", "核心包定义"),
    ("src/cmd/main/main.mbt", "CLI 入口"),
    ("examples/assets.json", "可运行示例数据"),
    ("src/freebie_radar_test.mbt", "单元测试"),
  ]
}

///|
/// Pure part of the self-check: given the files that are present,
/// return the required files that are missing. Kept separate from
/// the filesystem so it can be unit-tested without touching disk.

///|
pub fn missing_items(present : Array[String]) -> Array[String] {
  let missing : Array[String] = []
  for (path, _) in required_files() {
    if !present.contains(path) {
      missing.push(path)
    }
  }
  missing
}

///|
/// Run the self-check against a repository root directory.

///|
pub fn check_repo(root : String) -> Array[Check] {
  let checks : Array[Check] = []
  for (path, label) in required_files() {
    let full = root + "/" + path
    if @fs.path_exists(full) {
      checks.push({ name: path, passed: true, detail: label + "：存在", })
    } else {
      checks.push({ name: path, passed: false, detail: label + "：缺失", })
    }
  }
  checks
}

///|
pub fn all_passed(checks : Array[Check]) -> Bool {
  for check in checks {
    if !check.passed {
      return false
    }
  }
  true
}

///|
pub fn selfcheck_report(checks : Array[Check]) -> String {
  let mut passed = 0
  for check in checks {
    if check.passed {
      passed = passed + 1
    }
  }
  let mut out = "验收自检：\{passed}/\{checks.length()} 通过\n"
  for check in checks {
    let mark = if check.passed { "通过" } else { "缺失" }
    out = out + "- [\{mark}] \{check.name}（\{check.detail}）\n"
  }
  out
}

///|
/// Read a whole file as UTF-8 text. Used by the CLI.

///|
pub fn read_text_file(path : String) -> String raise {
  @fs.read_file_to_string(path)
}

///|
/// Write text to a file, creating or replacing it. Used by the CLI.

///|
pub fn write_text_file(path : String, content : String) -> Unit raise {
  @fs.write_string_to_file(path, content)
}
