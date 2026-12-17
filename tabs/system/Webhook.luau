-- DivineHub/tabs/system/Webhook.luau
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local WebhookMod = {}

local function toNum(val, fallback: number): number
	return (type(val) == "number") and val or fallback
end

function WebhookMod.build(parentPage, ctx, rows, orderBase: number)
	local localPlayer = Players.LocalPlayer
	local baseOrder = toNum(orderBase, 20)
	local webhookUrl = ""
	local pingEveryone = false
	local pingUserId = ""
	local pingRoleId = ""
	local sendStolenEgg = false
	local sentCount = 0
	local pendingCount = 0

	local section = Instance.new("Frame")
	section.Name = "Section_Webhook"
	section.LayoutOrder = baseOrder
	section.Size = UDim2.new(1, 0, 0, 0)
	section.AutomaticSize = Enum.AutomaticSize.Y
	section.BackgroundTransparency = 1
	section.Parent = parentPage

	local secLayout = Instance.new("UIListLayout")
	secLayout.Padding = UDim.new(0, 6)
	secLayout.SortOrder = Enum.SortOrder.LayoutOrder
	secLayout.Parent = section

	rows.createGroupHeader(section, "02", "WEBHOOK", 1)

	local _, dcBody = rows.createCollapsibleGroup(section, "DISCORD WEBHOOK", "◈", 2, true)

	rows.createUnderlineInputRow(dcBody, "Webhook URL", "https://discord.com/api/webhooks/...", "", 1, function(txt)
		webhookUrl = string.gsub(tostring(txt or ""), "^%s*(.-)%s*$", "%1")
	end, true)

	rows.createToggleRow(dcBody, "Ping everyone", pingEveryone, 2, function(v)
		pingEveryone = (v == true)
	end, true)

	rows.createUnderlineInputRow(dcBody, "ID user để ping", "ID user Discord", "", 3, function(txt)
		pingUserId = string.gsub(tostring(txt or ""), "%s+", "")
	end, true)

	rows.createUnderlineInputRow(dcBody, "ID role để ping", "ID role Discord", "", 4, function(txt)
		pingRoleId = string.gsub(tostring(txt or ""), "%s+", "")
	end, true)

	local sentLbl, pendingLbl = rows.createStatsRow(dcBody, "ĐÃ GỬI", "--", "ĐANG CHỜ", "--", 5, true)

	rows.createPillButton(dcBody, "Gửi thử một bài", "Thử", 6, function(btn)
		if webhookUrl == "" then
			btn.Text = "Thiếu URL"
			task.delay(1.1, function()
				if btn.Parent then
					btn.Text = "Thử"
				end
			end)
			return
		end

		pendingCount += 1
		pendingLbl.Text = tostring(pendingCount)
		btn.Text = "..."

		local prefix = ""
		if pingEveryone then
			prefix ..= "@everyone "
		end
		if pingRoleId ~= "" then
			prefix ..= "<@&" .. pingRoleId .. "> "
		end
		if pingUserId ~= "" then
			prefix ..= "<@" .. pingUserId .. "> "
		end

		local reqFn = (typeof(request) == "function" and request)
			or (typeof(http_request) == "function" and http_request)
			or (syn and type(syn.request) == "function" and syn.request)

		local ok = false
		if reqFn then
			ok = pcall(function()
				reqFn({
					Url = webhookUrl,
					Method = "POST",
					Headers = { ["Content-Type"] = "application/json" },
					Body = HttpService:JSONEncode({
						content = prefix .. "**DivineHub** — Test webhook thành công! (" .. tostring(localPlayer.Name) .. ")",
					}),
				})
			end)
		end

		pendingCount = math.max(0, pendingCount - 1)
		pendingLbl.Text = pendingCount > 0 and tostring(pendingCount) or "--"
		if ok then
			sentCount += 1
			sentLbl.Text = tostring(sentCount)
			btn.Text = "Đã gửi"
		else
			btn.Text = "Lỗi"
		end

		task.delay(1.1, function()
			if btn.Parent then
				btn.Text = "Thử"
			end
		end)
	end, false, false)

	local _, whatBody = rows.createCollapsibleGroup(section, "GỬI NHỮNG GÌ", "★", 3, true)

	rows.createToggleRow(whatBody, "Gửi trứng đã trộm", sendStolenEgg, 1, function(v)
		sendStolenEgg = (v == true)
	end, false)

	return { section = section }
end

return WebhookMod