-- User ids kept off the boards (m7-spec 8.4). Skipped on write, filtered on read, and their key
-- is removed when they next load. Add as [userId] = true.
return {} :: { [number]: boolean }
