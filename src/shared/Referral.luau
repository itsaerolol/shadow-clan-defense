-- Bringing people in and back (m7-spec 9.3, 9.5). Every number of it.
return {
	WELCOME = { koban = 200 }, -- a new member who came by an invite
	REFERRAL = { koban = 300 }, -- the inviter, when that member first wins
	REFERRAL_CAP = 5, -- paid referrals per inviter, ever
	AWAY_DAYS = 7,
	BACK = { koban = 300, boosts = { drum = 1 } },
}
