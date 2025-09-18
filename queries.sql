/*
This query calculates the number of working days between the start and end dates of a ticket,
excluding weekends (Saturday and Sunday) and location-specific public holidays.

It's useful for calculating metrics like 'time to resolve' that only account for
business hours, providing a more accurate measure of employee productivity.
*/

-- The first CTE (Common Table Expression) generates a series of dates for each ticket
-- from its start date to its end date.
with date_span as (
  select
    t.key,
    t.status,
    t.assignee,
    e.location,
    date(t.starttime) as start_date,
    date(t.endtime) as end_date,
    d
  from `ticketsTest.tickets` as t -- This table contains ticket-related information.
  left join `ticketsTest.employees` as e -- This table links employees to their locations.
    on t.assignee = e.name
  cross join unnest(generate_date_array(date(t.starttime), date(t.endtime))) as d
    -- `generate_date_array` creates an array of dates.
    -- `unnest` converts this array into a set of rows, one row per date.
),

-- The second CTE filters the generated dates to find only working days.
working_days as (
  select
    ds.key,
    ds.status,
    ds.assignee,
    ds.location,
    ds.start_date,
    ds.end_date,
    ds.d
  from date_span as ds
  left join `ticketsTest.holidays` as h -- This table stores public holidays.
    on h.date = ds.d
    -- The join condition matches the date and location.
    and (h.location = ds.location or h.location = 'All')
  where extract(dayofweek from ds.d) not in (1, 7) -- 1 is Sunday, 7 is Saturday.
    and h.date is null -- Excludes any dates that were found in the holidays table.
)

-- The final SELECT statement aggregates the results for each ticket.
select
  key,
  status,
  assignee,
  location,
  min(start_date) as starttime,
  max(end_date) as endtime,
  count(*) as actual_working_days, -- This counts the number of valid working days.
  date_diff(max(end_date), min(start_date), day) + 1 as total_days
    -- `date_diff` calculates the total number of days in the period, including weekends and holidays.
from working_days
group by key, status, assignee, location;
