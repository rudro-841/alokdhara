// Small date tools shared by the Insights and Summary screens.

const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct',
  'Nov', 'Dec'
];
const monthFull = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December'
];

/// The date without the time of day.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// The Monday of the week that contains [d].
DateTime mondayOf(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - 1));

/// [d] plus [n] days (n can be negative).
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Number of calendar days in the given [year] and [month] (1..12).
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;
