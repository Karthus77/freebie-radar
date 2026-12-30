///|
/// CLI entry point for Freebie Radar.
///
///   freebie-radar report --input examples/assets.json --today 2026-12-30
///       [--out-md report.md] [--out-json report.json]
///   freebie-radar selfcheck [--root .]
///   freebie-radar --help
///
/// The reference date is passed explicitly with `--today` so reports
/// are deterministic and reproducible.

///|
fn main {
  let args = @env.args()
  let argv = if args.length() > 1 { args[1:] } else { [] }
  if argv.is_empty() || flag_present(argv, "--help") || flag_present(argv, "-h") {
    println(usage())
    return
  }
  match argv[0] {
    "report" => run_report(argv)
    "selfcheck" => run_selfcheck(argv)
    other => {
      println("未知命令：\{other}\n")
      println(usage())
      @env.exit(1)
    }
  }
}

///|
fn usage() -> String {
  "白嫖雷达 Freebie Radar \{@lib.version()}\n" +
  "\n" +
  "用法：\n" +
  "  freebie-radar report --input <assets.json> --today <YYYY-MM-DD>\n" +
  "      [--out-md <report.md>] [--out-json <report.json>]\n" +
  "  freebie-radar selfcheck [--root <仓库目录>]\n" +
  "  freebie-radar --help\n" +
  "\n" +
  "说明：\n" +
  "  report     读取本地 JSON 资产文件，输出 Markdown 与 JSON 提醒报告。\n" +
  "  selfcheck  检查仓库是否具备 README、许可证、示例与测试。\n" +
  "  --today    参考日期（必填），格式 YYYY-MM-DD，例如 2026-12-30。\n"
}

///|
fn run_report(argv : ArrayView[String]) -> Unit {
  let input = flag_value(argv, "--input").unwrap_or("examples/assets.json")
  let today_text = match flag_value(argv, "--today") {
    Some(text) => text
    None => {
      println("缺少 --today 参考日期，例如：--today 2026-12-30")
      @env.exit(1)
      ""
    }
  }
  let today = match @lib.parse_date(today_text) {
    Some(date) => date
    None => {
      println("日期格式错误：\{today_text}，请用 YYYY-MM-DD")
      @env.exit(1)
      @lib.parse_date("1970-01-01").unwrap()
    }
  }
  let text = @lib.read_text_file(input) catch {
    _ => {
      println("无法读取资产文件：\{input}")
      @env.exit(1)
      ""
    }
  }
  let assets = @lib.parse_assets(text) catch {
    _ => {
      println(
        "资产文件解析失败：请检查 JSON 格式与必填字段（name、kind、due）",
      )
      @env.exit(1)
      []
    }
  }
  let report = @lib.build_report(assets, today)
  let markdown = @lib.render_markdown(report)
  let json = @lib.render_json(report)
  match flag_value(argv, "--out-md") {
    Some(path) => write_or_die(path, markdown)
    None => println(markdown)
  }
  match flag_value(argv, "--out-json") {
    Some(path) => write_or_die(path, json)
    None => println(json)
  }
}

///|
fn run_selfcheck(argv : ArrayView[String]) -> Unit {
  let root = flag_value(argv, "--root").unwrap_or(".")
  let checks = @lib.check_repo(root)
  println(@lib.selfcheck_report(checks))
  if !@lib.all_passed(checks) {
    @env.exit(1)
  }
}

///|
fn write_or_die(path : String, content : String) -> Unit {
  try {
    @lib.write_text_file(path, content)
    println("已写入：\{path}")
  } catch {
    _ => {
      println("无法写入文件：\{path}")
      @env.exit(1)
    }
  }
}

///|
fn flag_present(argv : ArrayView[String], flag : String) -> Bool {
  for arg in argv {
    if arg == flag {
      return true
    }
  }
  false
}

///|
fn flag_value(argv : ArrayView[String], flag : String) -> String? {
  let mut i = 0
  while i < argv.length() {
    if argv[i] == flag && i + 1 < argv.length() {
      return Some(argv[i + 1])
    }
    i = i + 1
  }
  None
}
