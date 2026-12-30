///|
/// A calendar date in the proleptic Gregorian calendar.
///
/// The core logic is kept free of any clock or timezone dependency:
/// callers pass a reference date explicitly, which keeps the rules
/// deterministic and easy to test.

///|
pub struct Date {
  year : Int32
  month : Int32
  day : Int32
}

///|
pub fn is_leap_year(year : Int32) -> Bool {
  year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
}

///|
pub fn days_in_month(year : Int32, month : Int32) -> Int32 {
  match month {
    1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
    4 | 6 | 9 | 11 => 30
    2 => if is_leap_year(year) { 29 } else { 28 }
    _ => 0
  }
}

///|
/// Parse a date from `YYYY-MM-DD`. Returns `None` for malformed input
/// or impossible dates (for example 2027-02-30 or 2023-02-29).

///|
pub fn parse_date(text : String) -> Date? {
  let parts = text.split("-").to_array()
  if parts.length() != 3 {
    return None
  }
  let year = parse_int_opt(parts[0])
  let month = parse_int_opt(parts[1])
  let day = parse_int_opt(parts[2])
  match (year, month, day) {
    (Some(y), Some(m), Some(d)) => {
      if m < 1 || m > 12 {
        return None
      }
      let max_day = days_in_month(y, m)
      if d < 1 || d > max_day {
        return None
      }
      Some({ year: y, month: m, day: d, })
    }
    _ => None
  }
}

///|
fn parse_int_opt(text : StringView) -> Int32? {
  Some(@string.parse_int(text).to_int()) catch {
    _ => None
  }
}

///|
/// Number of days from 1970-01-01 (which is day 0) to the given date.
/// Uses Howard Hinnant's civil-date algorithm, so leap years and
/// year boundaries are handled exactly.

///|
pub fn days_since_epoch(date : Date) -> Int32 {
  let y = if date.month <= 2 { date.year - 1 } else { date.year }
  let era = if y >= 0 { y / 400 } else { (y - 399) / 400 }
  let yoe = y - era * 400
  let mp = if date.month > 2 { date.month - 3 } else { date.month + 9 }
  let doy = (153 * mp + 2) / 5 + date.day - 1
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
  era * 146097 + doe - 719468
}

///|
/// Days from `from` to `to`. Negative when `to` is in the past.

///|
pub fn days_between(from : Date, to : Date) -> Int32 {
  days_since_epoch(to) - days_since_epoch(from)
}

///|
pub fn date_to_string(date : Date) -> String {
  "\{date.year}-\{pad2(date.month)}-\{pad2(date.day)}"
}

///|
fn pad2(value : Int32) -> String {
  if value < 10 {
    "0\{value}"
  } else {
    "\{value}"
  }
}
