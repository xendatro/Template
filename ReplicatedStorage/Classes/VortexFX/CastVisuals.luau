-- // Visual Config
local CONE_HEIGHT = 1
local LINE_THICKNESS = 25
local TRANSPARENCY = 0.8
local ALWAYS_ON_TOP = true

-- // CastVisualiser Class
local CastVisualiser = {}

-- // Private Methods \ --

-- // Public Methods \ --
function CastVisualiser:Raycast(Origin: Vector3, Direction: Vector3, RaycastParameters: RaycastParams?)
	local self: CastVisualiserPrivate = self

	-- Reuse the oldest visualizer if we exceed the maximum count
	if #self.ActiveVisuals >= self.MaxVisuals then
		local oldestVisual = table.remove(self.ActiveVisuals, 1)
		table.insert(self.ActiveVisuals, oldestVisual)
		self.CurrentVisual = oldestVisual
	else
		self.CurrentVisual = {
			CastOriginPart = self.CastOriginPart:Clone(),
			LineVisual = self.LineVisual:Clone(),
			ConeVisual = self.ConeVisual:Clone(),
			BoxVisual = self.BoxVisual,
			SphereVisual = self.SphereVisual
		}
		table.insert(self.ActiveVisuals, self.CurrentVisual)
	end

	local Cast = self.WorldRoot:Raycast(Origin, Direction, RaycastParameters)

	-- Set visual colors based on hit or no hit
	if Cast then
		self.CurrentVisual.CastOriginPart.CFrame = CFrame.lookAt(Origin, Cast.Position)
		self.CurrentVisual.LineVisual.Color3 = Color3.fromRGB(0, 255, 0) -- Green for hit
		self.CurrentVisual.ConeVisual.Color3 = Color3.fromRGB(0, 255, 0)

		self.CurrentVisual.LineVisual.Length = Cast.Distance - CONE_HEIGHT
		self.CurrentVisual.ConeVisual.CFrame = CFrame.new(0, 0, -Cast.Distance)
	else
		self.CurrentVisual.CastOriginPart.CFrame = CFrame.lookAt(Origin, Origin + Direction)
		self.CurrentVisual.LineVisual.Color3 = Color3.fromRGB(255, 0, 0) -- Red for no hit
		self.CurrentVisual.ConeVisual.Color3 = Color3.fromRGB(255, 0, 0)

		self.CurrentVisual.LineVisual.Length = Direction.Magnitude - CONE_HEIGHT
		self.CurrentVisual.ConeVisual.CFrame = CFrame.new(0, 0, -Direction.Magnitude)
	end

	self.CurrentVisual.BoxVisual.Visible = false
	self.CurrentVisual.SphereVisual.Visible = false

	self.CurrentVisual.CastOriginPart.Parent = self.WorldRoot:FindFirstChild("Terrain") or self.WorldRoot
end

-- Types
export type CastVisualiser = typeof(CastVisualiser)
type CastVisualiserPrivate = CastVisualiser & {
	Color: Color3,
	WorldRoot: WorldRoot,
	CastOriginPart: BasePart,
	MaxVisuals: number,
	ActiveVisuals: {any},
	CurrentVisual: any,
	Parent: Instance?,

	LineVisual: LineHandleAdornment,
	ConeVisual: ConeHandleAdornment,
	BoxVisual: BoxHandleAdornment,
	SphereVisual: SphereHandleAdornment,
}

-- // Main
local Visuals = {}

--[[

    CastVisualiser Visuals.new(Color: Color3?, WorldRoot: WorldRoot?, MaxVisuals: number?, Parent: Instance?)
        Creates and returns a CastVisualiser class.

--]]

local Meta = {__index = CastVisualiser}

function Visuals.new(Color: Color3?, WorldRoot: WorldRoot?, MaxVisuals: number?, Parent: Instance?): CastVisualiser
	local self: CastVisualiserPrivate = setmetatable({
		Color = Color or Color3.new(0, 0, 1),
		WorldRoot = WorldRoot or workspace,
		MaxVisuals = MaxVisuals or 10,
		ActiveVisuals = {},
		Parent = Parent or workspace,
	}, Meta)

	-- Origin Part
	local CastOriginPart = Instance.new("Part")
	CastOriginPart.Transparency = 1
	CastOriginPart.CanCollide = false
	CastOriginPart.CanQuery = false
	CastOriginPart.CanTouch = false
	CastOriginPart.Anchored = true
	CastOriginPart.Size = Vector3.one / 100

	self.CastOriginPart = CastOriginPart

	-- Visuals
	local LineHandleAdornment = Instance.new("LineHandleAdornment")
	LineHandleAdornment.Color3 = self.Color
	LineHandleAdornment.AlwaysOnTop = ALWAYS_ON_TOP
	LineHandleAdornment.Transparency = 0.2
	LineHandleAdornment.Thickness = LINE_THICKNESS
	LineHandleAdornment.ZIndex = 1
	LineHandleAdornment.Adornee = CastOriginPart
	LineHandleAdornment.Parent = CastOriginPart

	self.LineVisual = LineHandleAdornment

	local ConeHandleAdornment = Instance.new("ConeHandleAdornment")
	ConeHandleAdornment.Color3 = self.Color
	ConeHandleAdornment.AlwaysOnTop = ALWAYS_ON_TOP
	ConeHandleAdornment.Transparency = TRANSPARENCY
	ConeHandleAdornment.Radius = 0.05
	ConeHandleAdornment.Height = CONE_HEIGHT
	ConeHandleAdornment.SizeRelativeOffset = Vector3.new(0, 0, CONE_HEIGHT * 2)
	ConeHandleAdornment.ZIndex = 1
	ConeHandleAdornment.Adornee = CastOriginPart
	ConeHandleAdornment.Parent = CastOriginPart

	self.ConeVisual = ConeHandleAdornment

	local BoxHandleAdornment = Instance.new("BoxHandleAdornment")
	BoxHandleAdornment.Color3 = self.Color
	BoxHandleAdornment.AlwaysOnTop = ALWAYS_ON_TOP
	BoxHandleAdornment.Transparency = TRANSPARENCY
	BoxHandleAdornment.ZIndex = 0
	BoxHandleAdornment.Adornee = CastOriginPart
	BoxHandleAdornment.Parent = CastOriginPart

	self.BoxVisual = BoxHandleAdornment

	local SphereHandleAdornment = Instance.new("SphereHandleAdornment")
	SphereHandleAdornment.Color3 = self.Color
	SphereHandleAdornment.AlwaysOnTop = ALWAYS_ON_TOP
	SphereHandleAdornment.Transparency = TRANSPARENCY
	SphereHandleAdornment.ZIndex = 0
	SphereHandleAdornment.Adornee = CastOriginPart
	SphereHandleAdornment.Parent = CastOriginPart

	self.SphereVisual = SphereHandleAdornment

	-- Listen for WorldRoot changes
	self.WorldRoot.AncestryChanged:Connect(function()
		if not self.WorldRoot:IsDescendantOf(game) then
			self:Destroy()
		end
	end)

	-- Listen for Parent changes
	if self.Parent then
		self.Parent.AncestryChanged:Connect(function()
			if not self.Parent:IsDescendantOf(game) then
				self:Destroy()
			end
		end)
	end

	return self
end

function CastVisualiser:Destroy()
	-- Clean up all visuals and parts
	for _, visual in ipairs(self.ActiveVisuals) do
		if visual.CastOriginPart then
			visual.CastOriginPart:Destroy()
		end
		if visual.LineVisual then
			visual.LineVisual:Destroy()
		end
		if visual.ConeVisual then
			visual.ConeVisual:Destroy()
		end
		if visual.BoxVisual then
			visual.BoxVisual:Destroy()
		end
		if visual.SphereVisual then
			visual.SphereVisual:Destroy()
		end
	end
	self.ActiveVisuals = {}
end

return Visuals
