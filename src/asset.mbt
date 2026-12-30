///|
/// Error type for asset-file problems.

///|
pub suberror RadarError {
  RadarError(String)
}

///|
/// One expirable free asset: an API credit grant, a trial server,
/// a competition deadline, and so on.
///
/// `due` is `None` when the deadline has not been announced yet
/// (for example the MoonBit December season, whose dates are
/// "subject to official notice").

///|
pub(all) struct Asset {
  name : String
  kind : String
  due : Date?
  amount : String
  note : String
  remind_days : Int32
}

///|
pub enum Urgency {
  Expired
  Within7
  Within30
  Safe
  Unknown
}

///|
/// Classify by remaining days: expired, within 7 days, within
/// 30 days, safe, or unknown (no announced deadline).

///|
pub fn urgency_of(days_remaining : Int32?) -> Urgency {
  match days_remaining {
    None => Unknown
    Some(d) =>
      if d < 0 {
        Expired
      } else if d <= 7 {
        Within7
      } else if d <= 30 {
        Within30
      } else {
        Safe
      }
  }
}

///|
pub fn urgency_rank(urgency : Urgency) -> Int32 {
  match urgency {
    Expired => 0
    Within7 => 1
    Within30 => 2
    Safe => 3
    Unknown => 4
  }
}

///|
pub fn urgency_label(urgency : Urgency) -> String {
  match urgency {
    Expired => "已过期"
    Within7 => "7 天内"
    Within30 => "30 天内"
    Safe => "安全"
    Unknown => "未知"
  }
}

///|
pub fn urgency_key(urgency : Urgency) -> String {
  match urgency {
    Expired => "expired"
    Within7 => "within_7_days"
    Within30 => "within_30_days"
    Safe => "safe"
    Unknown => "unknown"
  }
}

///|
/// Remaining days from `today` to the asset's deadline.
/// `None` when the deadline has not been announced.

///|
pub fn days_remaining(asset : Asset, today : Date) -> Int32? {
  match asset.due {
    Some(due) => Some(days_between(today, due))
    None => None
  }
}

///|
/// Sort by urgency (most urgent first), then by remaining days
/// (soonest first, unknown deadlines last). The sort is stable:
/// assets that tie keep their input order.

///|
pub fn sort_assets(assets : Array[Asset], today : Date) -> Array[Asset] {
  let result : Array[Asset] = []
  for asset in assets {
    let key = sort_key(asset, today)
    let mut i = 0
    while i < result.length() &&
          compare_key(sort_key(result[i], today), key) <= 0 {
      i = i + 1
    }
    result.insert(i, asset)
  }
  result
}

///|
priv struct SortKey {
  rank : Int32
  days : Int32
}

///|
fn sort_key(asset : Asset, today : Date) -> SortKey {
  let urgency = urgency_of(days_remaining(asset, today))
  let days = match days_remaining(asset, today) {
    Some(d) => d
    None => 1000000
  }
  { rank: urgency_rank(urgency), days, }
}

///|
fn compare_key(a : SortKey, b : SortKey) -> Int32 {
  if a.rank != b.rank {
    a.rank - b.rank
  } else {
    a.days - b.days
  }
}

///|
/// Parse assets from a JSON document. The document is either a bare
/// array of asset objects or an object with an `"assets"` array.
/// Each asset needs `name` and `kind`; `due` may be a `YYYY-MM-DD`
/// string or `null`; `amount` and `note` default to `""`;
/// `remind_days` defaults to 7.

///|
pub fn parse_assets(text : String) -> Array[Asset] raise RadarError {
  let root = @json.parse(text) catch {
    _ => raise RadarError("invalid JSON input")
  }
  let items = match root {
    Array(items) => items
    Object(fields) =>
      match fields.get("assets") {
        Some(Array(items)) => items
        _ =>
          raise RadarError(
            "expected a JSON array or an object with an \"assets\" array",
          )
      }
    _ =>
      raise RadarError(
        "expected a JSON array or an object with an \"assets\" array",
      )
  }
  let assets : Array[Asset] = []
  for item in items {
    assets.push(parse_asset(item))
  }
  assets
}

///|
fn parse_asset(value : @json.Json) -> Asset raise RadarError {
  let fields = match value {
    Object(fields) => fields
    _ => raise RadarError("each asset must be a JSON object")
  }
  let name = match string_field(fields, "name") {
    Some(s) => s
    None => raise RadarError("each asset needs a \"name\" string")
  }
  let kind = match string_field(fields, "kind") {
    Some(s) => s
    None => raise RadarError("each asset needs a \"kind\" string")
  }
  let due = match fields.get("due") {
    Some(String(s)) =>
      match parse_date(s) {
        Some(date) => Some(date)
        None =>
          raise RadarError("invalid \"due\" date for asset \"\{name}\": \{s}")
      }
    Some(_) => None
    None => None
  }
  {
    name,
    kind,
    due,
    amount: string_field(fields, "amount").unwrap_or(""),
    note: string_field(fields, "note").unwrap_or(""),
    remind_days: int_field(fields, "remind_days").unwrap_or(7),
  }
}

///|
fn string_field(fields : Map[String, @json.Json], key : String) -> String? {
  match fields.get(key) {
    Some(String(s)) => Some(s)
    _ => None
  }
}

///|
fn int_field(fields : Map[String, @json.Json], key : String) -> Int32? {
  match fields.get(key) {
    Some(Number(n, ..)) => Some(n.to_int())
    _ => None
  }
}
