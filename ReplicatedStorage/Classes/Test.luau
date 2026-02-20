local Test = {}
Test.__index = Test

function Test.new(part: BasePart)
	local self = setmetatable({}, Test)
	
	self.Part = part
	
	return self
end


function Test:Disconnect()
	self.Part:Destroy()
	for _, connection in self.Connections do
		connection:Disconnect()
	end
end

return Test