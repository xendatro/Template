local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TagService = require(ReplicatedStorage.Services.TagService)
local Players = game:GetService("Players")

local Classes = ReplicatedStorage:WaitForChild("Classes")
local Services = ReplicatedStorage:WaitForChild("Services")

local Test = require(ReplicatedStorage.Classes.Test)


return function()

	TagService:Listen("Test", function(instance)
		return Test.new(instance)
	end, function(instance, Test: typeof(Test))

	end, workspace)
	
end