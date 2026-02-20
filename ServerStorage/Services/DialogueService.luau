local DialogueService = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Create Communication/Dialogue remotes (self-initialize)
local function getOrCreate(parent: Instance, className: string, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing then return existing end
	local instance = Instance.new(className)
	instance.Name = name
	instance.Parent = parent
	return instance
end

local Communication = getOrCreate(ReplicatedStorage, "Folder", "Communication")
local DialogueFolder = getOrCreate(Communication, "Folder", "Dialogue")
local ShowRemote: RemoteEvent = getOrCreate(DialogueFolder, "RemoteEvent", "Show") :: RemoteEvent
local HideRemote: RemoteEvent = getOrCreate(DialogueFolder, "RemoteEvent", "Hide") :: RemoteEvent

-- Show dialogue to a specific player
function DialogueService:Show(player: Player, name: string, text: string)
	ShowRemote:FireClient(player, name, text)
end

-- Show dialogue to all players
function DialogueService:ShowAll(name: string, text: string)
	ShowRemote:FireAllClients(name, text)
end

-- Hide dialogue for a specific player
function DialogueService:Hide(player: Player)
	HideRemote:FireClient(player)
end

-- Hide dialogue for all players
function DialogueService:HideAll()
	HideRemote:FireAllClients()
end

return DialogueService
