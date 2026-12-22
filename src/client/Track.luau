--!strict
-- Tells the server that a panel or an item's odds were opened (analytics only; the server checks the name and the rate).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Track") :: RemoteEvent

return function(kind: "panel" | "item", name: string)
	remote:FireServer(kind, name)
end
