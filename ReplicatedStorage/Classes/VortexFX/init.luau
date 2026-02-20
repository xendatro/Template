--[[
See the documentation before modifying this module

https://fancyducc.github.io/3D-Particle-System/getting-started/
--]]

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ObjectCache = require(script.ObjectCache)
local CastVisuals = require(script.CastVisuals)
local infod1, infod2, infod3, infod4, infod5 = false, false, false, false, false
local cache
local cullingconnection
local VortexFX = {}
local emitterIDs = {}
local pendingchecks = {}
VortexFX.__index = VortexFX

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function randomInRange(range)
	if typeof(range) == "NumberRange" then
		return range.Min + math.random() * (range.Max - range.Min)
	elseif typeof(range) == "number" then
		return range
	else
		return 0
	end
end

local function evaluateSequence(sequence, t)
	if typeof(sequence) == "number" then
		return sequence
	elseif typeof(sequence) == "NumberSequence" then
		for i = 1, #sequence.Keypoints do
			local keypoint = sequence.Keypoints[i]
			if keypoint.Time > t then
				if i == 1 then
					return keypoint.Value
				else
					local prevKeypoint = sequence.Keypoints[i-1]
					local alpha = (t - prevKeypoint.Time) / (keypoint.Time - prevKeypoint.Time)
					return lerp(prevKeypoint.Value, keypoint.Value, alpha)
				end
			end
		end
		return sequence.Keypoints[#sequence.Keypoints].Value
	elseif typeof(sequence) == "ColorSequence" then
		for i = 1, #sequence.Keypoints do
			local keypoint = sequence.Keypoints[i]
			if keypoint.Time > t then
				if i == 1 then
					return keypoint.Value
				else
					local prevKeypoint = sequence.Keypoints[i-1]
					local alpha = (t - prevKeypoint.Time) / (keypoint.Time - prevKeypoint.Time)
					return Color3.new(
						lerp(prevKeypoint.Value.R, keypoint.Value.R, alpha),
						lerp(prevKeypoint.Value.G, keypoint.Value.G, alpha),
						lerp(prevKeypoint.Value.B, keypoint.Value.B, alpha)
					)
				end
			end
		end
		return sequence.Keypoints[#sequence.Keypoints].Value
	end
	return sequence
end

local function CallV(func, funcName, ...)
	local success, result = pcall(func, ...)
	if not success then
		local errorm = result
		local pathtrace = script:GetFullName()
		local trace = debug.traceback(nil, 2)
		local args = {...}
		local argsInfo = {}
		for i, v in ipairs(args) do
			local valStr = typeof(v) == "table" and "Table" or tostring(v)
			table.insert(argsInfo, string.format("[%d] (%s): %s", i, typeof(v), valStr))
		end
		local errorMsg = string.format(
			"❗ VortexFX: [%s]❗\n❗Error located at '%s':❗\n❗Error Origin: %s❗ \n❗Stack Trace:❗",
			os.date("%Y-%m-%d %H:%M:%S"),
			pathtrace, 
			errorm
		)
		warn(errorMsg)
	end
	return success, result
end

function VortexFX.new(adornee)
	local self = setmetatable({}, VortexFX)
	self.adornee = adornee
	self.particles = {}
	self.enabled = false
	self.culled = false
	self.aggressiveculled = false
	self.focused = true
	self.limitedparticles = false
	self.rendering = true
	return self
end

function VortexFX:Create(props)
	local S_, F_ = CallV(function()
		self.acceleration = props.Acceleration or Vector3.new(0, 0, 0)
		self.referenceObject = props.ReferenceObject
		self.randomizedColor = props.RandomizedColor or false
		self.color = props.Color or (self.referenceObject and self.referenceObject:IsA("BasePart") and self.referenceObject.Color) or (self.randomizedColor and Color3.fromRGB(math.random(90, 255), math.random(90, 255), math.random(90, 255))) or Color3.fromRGB(255, 255, 255)
		self.keepOriginalColors = props.KeepOriginalColors or false
		self.drag = props.Drag or 0
		self.emissionDirection = props.EmissionDirection or Enum.NormalId.Top
		self.enabled = props.Enabled or true
		self.lifetime = props.Lifetime or NumberRange.new(5, 10)
		self.lightInfluenceEnabled = props.LightInfluenceEnabled or false
		self.lightBrightnessInfluence = props.LightBrightnessInfluence or 0
		self.lightInfluenceSensitivity = props.LightInfluenceSensitivity or 0
		self.lightColorInfluence = props.LightColorInfluence or 0
		self.lightEmission = props.LightEmission or 0
		self.ParticleFolder = props.ParticleFolder
		self.rate = props.Rate or 5
		self.cloneAdorneeRotation = props.CloneAdorneeRotation or false
		self.rotation = props.Rotation or Vector3.new(0, 0, 0)
		self.rotationSpeed = props.RotationSpeed or Vector3.new(0, 0, 0)
		self.lookAt = props.LookAt or nil
		self.size = props.Size or NumberSequence.new(1)
		self.speed = props.Speed or NumberRange.new(5)
		self.velocityInheritance = props.VelocityInheritance or 0
		self.velocityInheritor = props.VelocityInheritor or self.adornee
		self.spreadAngle = props.SpreadAngle or Vector3.new(0, 0, 0)
		self.transparency = props.Transparency or NumberSequence.new(0)
		self.keepOriginalTransparencies = props.KeepOriginalTransparencies or false
		self.amountPerEmission = props.AmountPerEmission or 1
		self.shape = props.Shape or Enum.PartType.Block
		self.particlesAreSolid = props.ParticlesAreSolid or false
		self.material = props.Material or Enum.Material.SmoothPlastic
		self.keepOriginalMaterials = props.KeepOriginalMaterials or false
		self.canCollide = props.CanCollide or false
		self.enableCollision = props.EnableCollision or false
		self.collisionRange = props.CollisionRange or nil
		self.emitLight = props.EmitLight or false
		self.manualLightProperties = props.ManualLightProperties or (self.emitLight and true)
		self.castShadow = props.CastShadow or false
		self.visualizeRaycasts = props.VisualizeRaycasts or false
		self.raycastVisuals = {}
		self.particleEmitter2D = props.ParticleEmitter2D
		self.trail = props.Trail
		self.isShapeMesh = props.IsShapeMesh or false
		self.meshId = props.MeshID
		self.textureId = props.TextureID
		self.faceVelocity = props.FaceVelocity or false
		self.faceVelocitySmoothness = props.FaceVelocitySmoothness or 0.5
		self.windAffectsDrag = props.WindAffectsDrag or false
		self.trajectorialVertices = props.TrajectorialVertices or {}
		self.trajectorialSmoothening = props.TrajectorialSmoothening or 0.1
		self.audioReactive = props.AudioReactive
		self.audioInfluencedColor = props.AudioInfluencedColor or false
		self.audioInfluencedSpeed = props.AudioInfluencedSpeed or false
		self.audioInfluencedSize = props.AudioInfluencedSize or false
		self.audioIndependentSpeed = props.AudioIndependentSpeed or false
		self.audioIndependentSize = props.AudioIndependentSize or false
		self.audioIndependentColor = props.AudioIndependentColor or false
		self.audioMultiplierSpeed = props.AudioMultiplierSpeed or 1
		self.audioMultiplierSize = props.AudioMultiplierSize or 1
		self.hueShift = props.AudioHueShift or 0.15
		self.beatDetectionThreshold = props.BeatDetectionThreshold or 22.5
		self.onCollision = props.OnCollision or nil
		self.OnBeat = props.OnBeat or nil
		self.constantFunction = props.ConstantFunction or nil
		self.OnSpawn = props.OnSpawn or nil
		self.HalfLife = props.HalfLife or nil
		self.OnDeath = props.OnDeath or nil
		self.instability = props.Instability or 0
		self.instabilityIntensity = props.InstabilityIntensity or 0
		self.instabilitySmoothness = props.InstabilitySmoothness or 0.5
		self.EmitterID = props.EmitterID or "Default"
		self.flipbook = props.Flipbook
		self.flipbookMode = props.FlipbookMode or Enum.ParticleFlipbookMode.OneShot
		self.flipbookFrameRate = props.FlipbookFrameRate or 2
		self.flipbookStartRandom = props.FlipbookStartRandom or false
		self.cullingEnabled = props.CullingEnabled or false
		self.singularParticleCulling = props.SingularParticleCulling or false
		self.aggressiveCullingEnabled = props.AggressiveCullingEnabled or false
		self.focusAware = props.FocusAware or false
		self.frameRate = props.FrameRate or 60
		self.adaptiveFrameRate = props.adaptiveFrameRate or false
		self.renderDistance = props.RenderDistance or 514
		self.maximumParticleCount = props.MaximumParticleCount or 240
		self.minimumParticleCount = props.MinimumParticleCount or 5
		self.adaptiveParticleLimits = props.AdaptiveParticleLimits or false
		self.cullingExtentsOffset = props.CullingExtentsOffset or Vector3.new(0, 0, 0)
		self.emissionShape = props.EmissionShape or Enum.ParticleEmitterShape.Box
		self.Grouped = props.Grouped or false
		self.GroupAmount = props.GroupAmount or 1
		self.ParticlesPerGroup = props.ParticlesPerGroup or 10
		self.GroupBehavior = props.GroupBehavior or "Follow"
		self.GroupRotationBehavior = props.GroupRotationBehavior or "Clone"
		self.GroupBehaviorOnHeartDeath = props.GroupBehaviorOnHeartDeath or "Scatter"
		self.ScatterPower = props.ScatterPower or 10
		self.AvoidDistance = props.AvoidDistance or 5
		self.ClusterDistance = props.ClusterDistance or 2
		self.GroupWalkExtents = props.GroupWalkExtents or Vector3.new(5, 5, 5)
		self.GroupWalkAggression = props.GroupWalkAggression or 0.5
		self.OneToOneOffset = props.OneToOneOffset or Vector3.new(0, 0, 0)
		self.GroupKillDelay = props.GroupKillDelay or nil
		self.GroupOrbitRange = props.GroupOrbitRange or 10
		self.GroupOrbitAxis = props.GroupOrbitAxis or Vector3.new(0, 1, 0)
		self.GroupOrbitSpeed = props.GroupOrbitSpeed or 1
		self.GroupOrbitSmoothing = props.GroupOrbitSmoothing or 1
		self.groups = {}
		self.totalGroupsCreated = 0
		self.currentGroup = 1
		self.currentGroupParticleCount = 0
		self.Attractor = props.Attractor or nil
		self.Repulsor = props.Repulsor or nil
		self.AttractorRange = props.AttractorRange or 40
		self.RepulsorRange = props.RepulsorRange or 40
		self.AttractorStyle = props.AttractorStyle or Enum.EasingStyle.Linear
		self.RepulsorStyle = props.RepulsorStyle or Enum.EasingStyle.Linear
		self.AttractorIntensity = props.AttractorIntensity or 10
		self.RepulsorIntensity = props.RepulsorIntensity or 10
		self.CollisionGroup = props.CollisionGroup or "Default"
		
		print(self.velocityInheritor)
		if self.manualLightProperties then
			self.lightBrightness = props.LightBrightness or "NoValue"
			self.lightColor = props.LightColor or "NoValue"
			self.lightRange = props.LightRange or "NoValue"
			self.lightShadows = props.LightShadows or "NoValue"
		end

		if self.EmitterID ~= "Default" then
			VortexFX.RegisterEmitter(self)
		end
		
		if self.Grouped then
			
		end

		if self.referenceObject then
			if self.referenceObject:IsA("Model") then
				if not self.referenceObject.PrimaryPart then
					print("⚠️ VortexFX: ReferenceObject Model must have a PrimaryPart set. ⚠️")
					self.referenceObject = nil
				end
			elseif not self.referenceObject:IsA("BasePart") then
				print("⚠️ VortexFX: ReferenceObject must be either a BasePart or a Model with a PrimaryPart. ⚠️")
				self.referenceObject = nil
			end
		end

		if self.referenceObject and self.adornee == self.referenceObject then
			print("⚠️ VortexFX: Adornee cannot be the same as ReferenceObject. ReferenceObject will be ignored. ⚠️")
			self.referenceObject = nil
		end

		if self.emissionShape == Enum.ParticleEmitterShape.Disc then
			print("⚠️ VortexFX: Disc Emission Shape is obsolete with 3D Particles, set to Cylinder and rotate Adornee to the direction you need. ⚠️")
		end
		if RunService:IsServer() and (self.cullingEnabled or self.aggressiveCullingEnabled) then print("⚠️ VortexFX: Culling is only available on client scripts running VortexFX ⚠️") end
		if RunService:IsServer() and self.focusAware then print("⚠️ VortexFX: FocusAware is only available on client scripts running VortexFX ⚠️") end
		if RunService:IsServer() and self.renderDistance ~= 514 then print("⚠️ VortexFX: RenderDistance is only available on client scripts running VortexFX ⚠️") end
		if RunService:IsServer() and self.adaptiveParticleLimits then print("⚠️ VortexFX: AdaptiveParticleLimits is only available on client scripts running VortexFX ⚠️") end
		if RunService:IsServer() and self.cullingExtentsOffset ~= Vector3.new(0, 0, 0) then print("⚠️ VortexFX: AdaptiveParticleLimits is only available on client scripts running VortexFX ⚠️") end

		if props.IsShapeMesh then print("⚠️ VortexFX: The IsShapeMesh property is deprecated. Please use a MeshPart as your ReferenceObject instead. ⚠️") end
		if props.MeshID then print("⚠️ VortexFX: The MeshID property is deprecated. Please use a MeshPart as your ReferenceObject instead. ⚠️") end
		if props.TextureID then print("⚠️ VortexFX: The TextureID property is deprecated. Please apply textures to your ReferenceObject instead. ⚠️") end
		if props.ParticleEmitter2D then print("⚠️ VortexFX: The ParticleEmitter2D property is deprecated. Please apply particles to your ReferenceObject instead. ⚠️") end
		if props.Trail then print("⚠️ VortexFX: The Trail property is deprecated. Please apply trails to your ReferenceObject instead. ⚠️") end
		if props.EmitLight then print("⚠️ VortexFX: The EmitLight property is deprecated. Please apply lights to your ReferenceObject instead. ⚠️") end
		if props.LightEmission then print("⚠️ VortexFX: The LightEmission property is deprecated. Please apply color changes to your particle object instead. ⚠️") end


		local template = Instance.new("Part")
		template.Size = Vector3.new(0.1, 0.1, 0.1)
		template.Anchored = true
		template.CanCollide = self.canCollide
		template.CastShadow = self.castShadow
		if not self.keepOriginalMaterials then
			template.Material = self.material
		end
		if not self.referenceObject then
			if not workspace:FindFirstChild("ParticleCache") then
				local cachefolder = Instance.new("Folder")
				cache = cachefolder
				cache.Parent = workspace
				cache.Name = "ParticleCache"
			end

			self.objectCache = ObjectCache.new(template, 75, cache)
		end

		self.activeParts = {}
		self.particles = {}

		if self.enabled == true then
			self:Start()
		end
	end)
end

function VortexFX.RegisterEmitter(emitter)
	local S_, F_ = CallV(function()
		if emitter.EmitterID ~= "Default" then
			if emitterIDs[emitter.EmitterID] then
				if pendingchecks[emitter.EmitterID] then
					table.insert(pendingchecks[emitter.EmitterID], emitter)
					return
				end
				pendingchecks[emitter.EmitterID] = {emitterIDs[emitter.EmitterID], emitter}
				task.delay(1, function()
					local conflictingEmitters = pendingchecks[emitter.EmitterID]
					local confliction = emitter.EmitterID
					if conflictingEmitters then
						local emitterPaths = {}
						for _, e in ipairs(conflictingEmitters) do
							local hierarchypath = {}
							while e.adornee do
								table.insert(hierarchypath, 1, e.adornee.Name)
								e.adornee = e.adornee.Parent
							end
							table.insert(emitterPaths, "game." .. table.concat(hierarchypath, "."))
							e.EmitterID = "Default"
						end
						local formatted = "{\n"
						for i, path in ipairs(emitterPaths) do
							formatted = formatted .. string.format("    [%d] = \"%s\",\n", i, path)
						end
						formatted = formatted .. "}"
						local warningMessage = string.format("⚠️ VortexFX: %d Emitters with ID: \"%s\" detected. Only one ID can be in use per emitter. Emitter list: %s ⚠️",
							#emitterPaths, confliction, formatted)
						print(warningMessage)
						pendingchecks[confliction] = nil
						task.delay(.25, function()
							print("⚠️ VortexFX: All ID repetitions have been replaced with 'Default' and have been disabled from GetEmitterFromID ⚠️")
						end)
					end
				end)
			else
				emitterIDs[emitter.EmitterID] = emitter
			end
		end
	end)
end

function VortexFX:GetEmitterFromID(emitterID)
	return emitterIDs[emitterID]
end

function VortexFX:RCIP(part, usage)
	local ve = "NIL"
	if typeof(part) == "Vector3" then
		return part
	end
	if part:IsA("Attachment") then
		ve = "ATTACHMENT"
		return part.WorldPosition
	elseif part:IsA("BasePart") then
		ve = "PART"
		part = part
	else
		ve = "NONE"
		return Vector3.new(0, 0, 0)
	end

	local randomPoint
	local size = part.Size
	local shape
	if part:IsA("BasePart") and not part:IsA("MeshPart") and not part:IsA("UnionOperation") then
		shape = part.Shape
	end
	if usage == "EmissionShape" then
		if self.emissionShape == Enum.ParticleEmitterShape.Sphere then
			local theta = math.random() * 2 * math.pi
			local phi = math.acos(2 * math.random() - 1)
			local r = math.min(size.X, size.Y, size.Z) / 2 * math.pow(math.random(), 1/3)
			randomPoint = Vector3.new(
				r * math.sin(phi) * math.cos(theta),
				r * math.sin(phi) * math.sin(theta),
				r * math.cos(phi)
			)
		elseif self.emissionShape == Enum.ParticleEmitterShape.Cylinder then
			local theta = math.random() * 2 * math.pi
			local r = size.X / 2 * math.sqrt(math.random())
			local height = size.Y
			randomPoint = Vector3.new(
				r * math.cos(theta),
				(math.random() - 0.5) * height,
				r * math.sin(theta)
			)
		else
			randomPoint = Vector3.new(
				(math.random() - 0.5) * size.X,
				(math.random() - 0.5) * size.Y,
				(math.random() - 0.5) * size.Z
			)
		end
	elseif usage == "Shape" then
		if shape == Enum.PartType.Ball then
			local theta = math.random() * 2 * math.pi
			local phi = math.acos(2 * math.random() - 1)
			local r = math.min(size.X, size.Y, size.Z) / 2 * math.pow(math.random(), 1/3)
			randomPoint = Vector3.new(
				r * math.sin(phi) * math.cos(theta),
				r * math.sin(phi) * math.sin(theta),
				r * math.cos(phi)
			)
		elseif shape == Enum.PartType.Cylinder then
			local theta = math.random() * 2 * math.pi
			local r = size.X / 2 * math.sqrt(math.random())
			local height = size.Y
			randomPoint = Vector3.new(
				r * math.cos(theta),
				(math.random() - 0.5) * height,
				r * math.sin(theta)
			)
		else
			randomPoint = Vector3.new(
				(math.random() - 0.5) * size.X,
				(math.random() - 0.5) * size.Y,
				(math.random() - 0.5) * size.Z
			)
		end
	end
	if randomPoint == nil then
		randomPoint = Vector3.new(0, 0, 0)
	end

	return part.CFrame * randomPoint
end

function VortexFX:Update(dt)
	local S_, F_ = CallV(function()
		local camera = nil
		if RunService:IsClient() then
			camera = workspace.CurrentCamera
		end
		if not self.enabled and #self.particles == 0 then
			RunService:UnbindFromRenderStep("VortexFX_" .. tostring(self))
			return
		end
		--[[if self.aggressiveculled and RunService:IsClient() then return end--]]
		local loudness = 0
		if self.audioReactive and self.audioReactive:IsA("Sound") and self.audioReactive.Playing then
			loudness = self.audioReactive.PlaybackLoudness / 100
		end
		local attractors = {}
		if self.Attractor then
			if typeof(self.Attractor) == "table" then
				attractors = self.Attractor
			else
				table.insert(attractors, self.Attractor)
			end
		end

		local repulsors = {}
		if self.Repulsor then
			if typeof(self.Repulsor) == "table" then
				repulsors = self.Repulsor
			else
				table.insert(repulsors, self.Repulsor)
			end
		end
		if self.enabled --[[and (RunService:IsClient() and not self.culled and self.focused and self.rendering)--]] then
			self.lastEmitTime = self.lastEmitTime + dt
			local particlesToEmit = math.floor(self.lastEmitTime * self.rate)
			for _ = 1, particlesToEmit do
				self:EmitParticle(self.amountPerEmission)
			end
			self.lastEmitTime = self.lastEmitTime - (particlesToEmit / self.rate)
		end
		for i = #self.particles, 1, -1 do
			local particle = self.particles[i]
			particle.age = particle.age + dt
			local t = particle.age / particle.lifetime
			if self.singularParticleCulling then
				local particlePosition = particle.model and particle.part.PrimaryPart.Position or particle.part.Position
				local _, inview = camera:WorldToViewportPoint(particlePosition)

				if not inview then
					if particle.light then particle.light:Destroy() end
					if self.referenceObject then
						particle.part:Destroy()
					else
						self.objectCache:ReturnPart(particle.part)
					end
					table.remove(self.particles, i)
					continue
				end
			end
			if t > 1 then
				if particle.isHeart and particle.group then
					local group = particle.group
					if self.GroupBehaviorOnHeartDeath == "Scatter" then
						for _, p in ipairs(group.particles) do
							if p ~= particle then
								p.velocity = p.velocity + Vector3.new(math.random(-1,1), math.random(-1,1), math.random(-1,1)).Unit * self.ScatterPower
								p.group = nil
							end
						end
						group.heart = nil
					elseif self.GroupBehaviorOnHeartDeath == "Continue" then
						for _, p in ipairs(group.particles) do
							if p ~= particle then
								p.velocity = particle.velocity
								p.rotation = particle.rotation
								p.group = nil
							end
						end
						group.heart = nil
					elseif self.GroupBehaviorOnHeartDeath == "Reassign" then
						local newHeart
						local minAge = math.huge

						for _, p in ipairs(group.particles) do
							if p ~= particle and p.age <= p.lifetime and p.age < minAge then
								minAge = p.age
								newHeart = p
							end
						end

						if newHeart then
							newHeart.isHeart = true
							group.heart = newHeart
						else
							self.groups[group] = nil
						end
					elseif self.GroupBehaviorOnHeartDeath == "Kill" then
						group.heart = nil
						task.spawn(function()
							for _, p in ipairs(group.particles) do
								if p ~= particle then
									p.age = p.lifetime + 1
								end
								if self.GroupKillDelay ~= nil then
									task.wait(self.GroupKillDelay)
								end
							end
						end)
					end
				end
				if self.visualizeRaycasts then
					particle.raycastvisualizer:Destroy()
				end
				if particle.light then particle.light:Destroy() end
				if self.referenceObject then
					particle.part:Destroy()
				else
					self.objectCache:ReturnPart(particle.part)
				end
				if self.OnDeath then
					self.OnDeath(particle.part)
				end
				self.activeParts[particle.part] = nil
				table.remove(self.particles, i)
			elseif t >= 0.5 and not particle.halfLifeTriggered then
				if self.HalfLife then
					task.spawn(function()
						self.HalfLife(particle.part)
					end)
				end
				particle.halfLifeTriggered = true
			end
			
			if particle.group and not particle.isHeart then
				local heart = particle.group.heart
				if heart then
					if not self.keepOriginalColors then
						particle.part.Color = heart.part.Color
					end
					if not self.keepOriginalTransparencies then
						particle.part.Transparency = heart.part.Transparency
					end
					particle.size = heart.size

					local dirToHeart = (heart.part.Position - particle.part.Position)
					local distanceToHeart = dirToHeart.Magnitude
					if self.GroupBehavior == "Cluster" then
						if distanceToHeart > self.ClusterDistance then
							particle.velocity = dirToHeart.Unit * (distanceToHeart - self.ClusterDistance) * 10
						else
							particle.velocity = Vector3.new(0,0,0)
						end
					elseif self.GroupBehavior == "Follow" then
						particle.velocity = particle.velocity:Lerp(dirToHeart.Unit * heart.velocity.Magnitude, 0.1)
					elseif self.GroupBehavior == "Walk" then
						local randomOffset = Vector3.new(math.random(-5, 5), math.random(-5, 5), math.random(-5, 5))
						particle.velocity = (particle.velocity + dirToHeart.Unit * heart.velocity.Magnitude * self.GroupWalkAggression) + randomOffset
					elseif self.GroupBehavior == "Avoid" then
						particle.velocity = -dirToHeart.Unit * (self.AvoidDistance - distanceToHeart) * 10
					elseif self.GroupBehavior == "OneToOne" then
						particle.part.CFrame = heart.part.CFrame * CFrame.new(self.OneToOneOffset)
						particle.part.Size = heart.part.Size
					elseif self.GroupBehavior == "Orbit" then
						particle.orbitAngle = particle.orbitAngle or math.random() * 2 * math.pi
						particle.orbitSpeed = self.GroupOrbitSpeed
						particle.orbitAngle = particle.orbitAngle + particle.orbitSpeed * dt
						local heartPosition = heart.part.Position
						local orbitRadius = self.GroupOrbitRange
						local orbitAxis = self.GroupOrbitAxis.Unit
						local arbitraryVector = Vector3.new(1, 0, 0)
						
						if math.abs(orbitAxis:Dot(arbitraryVector)) > 0.99 then
							arbitraryVector = Vector3.new(0, 1, 0)
						end
						
						local orbitPlaneVector = orbitAxis:Cross(arbitraryVector).Unit
						local cframe = CFrame.fromAxisAngle(orbitAxis, particle.orbitAngle)
						local desiredPosition = heartPosition + cframe:VectorToWorldSpace(orbitPlaneVector * orbitRadius)
						local currentPosition = particle.part.Position
						local toDesired = desiredPosition - currentPosition
						local desiredVelocity = toDesired.Unit * particle.orbitSpeed * orbitRadius
						if self.GroupOrbitSmoothing >= 0.99 then
							particle.velocity = desiredVelocity
						else
							particle.velocity = particle.velocity:Lerp(desiredVelocity, self.GroupOrbitSmoothing)
						end
						
					end
					if self.GroupRotationBehavior == "Clone" then
						particle.part.CFrame = CFrame.new(particle.part.Position) * (heart.part.CFrame - heart.part.CFrame.Position)
					end
				end
			end
			local size
			if typeof(self.size) == "NumberSequence" then
				size = evaluateSequence(self.size, t)
			elseif typeof(self.size) == "Vector3" then
				size = Vector3.new(
					self.size.X,
					self.size.Y,
					self.size.Z
				)
			else
				size = self.size
			end
			local rotationCFrame = CFrame.fromEulerAnglesXYZ(
				math.rad(particle.rotSpeed.X * dt),
				math.rad(particle.rotSpeed.Y * dt),
				math.rad(particle.rotSpeed.Z * dt)
			)
			local baseColor = typeof(self.color) == "ColorSequence" and evaluateSequence(self.color, t) or self.color
			local scaleFactor = typeof(size) == "number" and size or size
			local transparency = evaluateSequence(self.transparency, t)
			local particlePosition = particle.model and particle.part.PrimaryPart.Position or particle.part.Position
			local influencedColor = baseColor
			local totalLightInfluence = Vector3.new(0, 0, 0)
			local totalColorInfluence = Vector3.new(0, 0, 0)
			local totalBrightnessInfluence = 0
			local lightPosition
			if self.lightInfluenceEnabled then
				for _, light in ipairs(workspace:GetDescendants()) do
					if light:IsA("PointLight") or light:IsA("SpotLight") then
						if light.Parent:IsA("BasePart") then
							lightPosition = light.Parent.Position
						elseif light.Parent:IsA("Attachment") then
							lightPosition = light.Parent.WorldPosition
						end
						local distance = (lightPosition - particlePosition).Magnitude
						if distance <= light.Range then
							local influence = 1 - (distance / light.Range)
							local brightnessMultiplier = math.clamp(light.Brightness / self.lightInfluenceSensitivity, 0, 1)
							local colorInfluence = influence * self.lightColorInfluence * brightnessMultiplier
							local brightnessInfluence = influence * self.lightBrightnessInfluence * brightnessMultiplier
							local isVisible = true
							if isVisible then
								local lightColorVector = Vector3.new(light.Color.R, light.Color.G, light.Color.B)
								totalLightInfluence = totalLightInfluence + (lightColorVector - Vector3.new(baseColor.R, baseColor.G, baseColor.B)) * colorInfluence
								local brightnessDifference = light.Brightness - 1
								totalBrightnessInfluence = totalBrightnessInfluence + brightnessDifference * brightnessInfluence
							end
						end
					end
				end
			end

			local finalColorVector = Vector3.new(
				math.clamp(baseColor.R + totalLightInfluence.X, 0, 1),
				math.clamp(baseColor.G + totalLightInfluence.Y, 0, 1),
				math.clamp(baseColor.B + totalLightInfluence.Z, 0, 1)
			)
			local finalBrightness = math.clamp(1 + totalBrightnessInfluence, 0, 1)
			finalColorVector = finalColorVector * finalBrightness

			if self.lightInfluenceEnabled then
				influencedColor = Color3.new(finalColorVector.X, finalColorVector.Y, finalColorVector.Z)
				if particle.model then
					for _, p in ipairs(particle.part:GetDescendants()) do
						if p:IsA("BasePart") then
							if not self.lightInfluencedColor and not self.keepOriginalColors then
								p.Color = influencedColor
							end
						end
					end
				else
					if not self.lightInfluencedColor and not self.keepOriginalColors then
						particle.part.Color = influencedColor
					end
				end
			end

			if #self.trajectorialVertices > 0 and ((self.Grouped and particle.isHeart) or (not self.Grouped)) then
				local currentGoal = self.trajectorialVertices[particle.currentVertexIndex]
				local targetPosition = self:RCIP(currentGoal, "Shape")
				local directionToGoal = (targetPosition - (particle.model == true and particle.part.PrimaryPart.Position or particle.part.Position)).Unit
				local lerpedDirection = particle.velocity.Unit:Lerp(directionToGoal, self.trajectorialSmoothening).Unit

				if not particle.frozen then
					particle.velocity = lerpedDirection * particle.initialSpeed * self.audioMultiplierSpeed

					if (particle.model == true and particle.part.PrimaryPart.Position - targetPosition or particle.part.Position - targetPosition).Magnitude < 1 then
						particle.currentVertexIndex = (particle.currentVertexIndex % #self.trajectorialVertices) + 1
					end
				end
			end

			if self.constantFunction then
				task.spawn(function()
					self.constantFunction(particle.part)
				end)
			end
			local currentColor = typeof(self.color) == "ColorSequence" and evaluateSequence(self.color, t) or self.color
			if particle.model then
				for _, p in ipairs(particle.part:GetDescendants()) do
					if p:IsA("BasePart") then
						if not self.lightInfluenceEnabled and self.audioInfluencedColor == false and not self.keepOriginalColors then
							if self.randomizedColor then
								p.Color = particle.randomColor
							else
								p.Color = currentColor
							end
						end
						if not self.keepOriginalTransparencies then
							p.Transparency = transparency
						end
					end
				end
				particle.part:ScaleTo(particle.originalSize * (scaleFactor / particle.originalSize))
				particle.part:SetPrimaryPartCFrame(particle.part.PrimaryPart.CFrame * rotationCFrame)
			else
				if not self.lightInfluenceEnabled and self.audioInfluencedColor == false and not self.keepOriginalColors then
					if self.randomizedColor then
						particle.part.Color = particle.randomColor
					else
						particle.part.Color = currentColor
					end
				end
				local newSize = particle.originalSize * scaleFactor
				if typeof(particle.originalSize) == "number" then
					newSize = Vector3.new(newSize, newSize, newSize)
				elseif typeof(particle.originalSize) == "Vector3" then
					newSize = Vector3.new(
						particle.originalSize.X * scaleFactor, 
						particle.originalSize.Y * scaleFactor, 
						particle.originalSize.Z * scaleFactor
					)
				end
				particle.part.Size = newSize
				if not self.keepOriginalTransparencies then
					particle.part.Transparency = transparency
				end
				if not particle.frozen then
					if typeof(self.rotation) == "CFrame" then
						particle.part.CFrame = particle.part.CFrame * rotationCFrame
					else
						particle.part.Orientation += particle.rotSpeed * dt
					end

				end
			end

			local windAcceleration = game:GetService("Workspace").GlobalWind
			if (self.Grouped and particle.isHeart) or (not self.Grouped) then
				if self.windAffectsDrag then
					particle.velocity = particle.velocity + (self.acceleration + windAcceleration) * dt
				else
					particle.velocity = particle.velocity + self.acceleration * dt
				end
			end
			if (self.Grouped and particle.isHeart) or (not self.Grouped) then
				particle.velocity = particle.velocity * (1 - self.drag * dt)
			end

			if self.faceVelocity and not self.lookAt then
				local velocityDirection = (particle.velocity + particle.currentJitterOffset).Unit
				local targetCFrame
				if particle.model then
					targetCFrame = CFrame.new(particle.part.PrimaryPart.Position, particle.part.PrimaryPart.Position + velocityDirection)
					particle.part:SetPrimaryPartCFrame(particle.part.PrimaryPart.CFrame:Lerp(targetCFrame, self.faceVelocitySmoothness))
				else
					targetCFrame = CFrame.new(particle.part.Position, particle.part.Position + velocityDirection)
					particle.part.CFrame = particle.part.CFrame:Lerp(targetCFrame, self.faceVelocitySmoothness)
				end
			end

			if self.lookAt then
				local lookAtPosition
				if typeof(self.lookAt) == "Instance" then
					if self.lookAt:IsA("Attachment") then
						lookAtPosition = self.lookAt.WorldPosition
					elseif self.lookAt:IsA("BasePart") then
						lookAtPosition = self.lookAt.Position
					else
						warn("⚠️ VortexFX: LookAt must be a BasePart or an Attachment when using an instance for LookAt. ⚠️")
					end
				elseif typeof(self.lookAt) == "CFrame" then
					lookAtPosition = self.lookAt.Position
				elseif typeof(self.lookAt) == "Vector3" then
					lookAtPosition = self.lookAt
				else
					warn("⚠️ VortexFX: LookAt must be a CFrame, Vector3, Attachment, or BasePart only. ⚠️")
				end

				if lookAtPosition then
					local targetCFrame = CFrame.new(particle.part.Position, lookAtPosition)
					if particle.model then
						particle.part:SetPrimaryPartCFrame(targetCFrame)
					else
						particle.part.CFrame = targetCFrame
					end
				end
			end


			if self.instability > 0 then
				particle.lastJitterTime = particle.lastJitterTime + dt
				if particle.lastJitterTime >= (1 / particle.instabilityIntensity) then
					local jitterMagnitude = particle.instability * (math.random() * 2 - 1)
					local jitterDirection = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
					particle.targetJitterOffset = jitterDirection * jitterMagnitude
					particle.lastJitterTime = 0
				end

				local lerpAlpha = math.clamp(self.instabilitySmoothness * dt, 0, 1)
				particle.currentJitterOffset = particle.currentJitterOffset:Lerp(particle.targetJitterOffset, lerpAlpha)

				if particle.model then
					particle.part:SetPrimaryPartCFrame(particle.part.PrimaryPart.CFrame + particle.currentJitterOffset)
				else
					particle.part.Position = particle.part.Position + particle.currentJitterOffset
				end
			end

			if self.enableCollision then
				local originalPosition = particle.model and particle.part.PrimaryPart.Position or particle.part.Position
				local targetPosition = originalPosition + particle.velocity * dt
				local movement = targetPosition - originalPosition
				local distance = movement.Magnitude
				local direction = movement.Unit

				local raycastParams = RaycastParams.new()
				raycastParams.FilterType = Enum.RaycastFilterType.Exclude
				raycastParams.FilterDescendantsInstances = {self.adornee, particle.part}

				local function checkCollision(origin, dir, dist)
					local result = workspace:Raycast(origin, dir * dist, raycastParams)

					if self.visualizeRaycasts then
						particle.raycastvisualizer:Raycast(origin, dir * dist, raycastParams)
					end

					return result
				end

				local collisionFound = false
				local closestHitDistance = distance
				local closestHitNormal
				local particleSize = particle.model and particle.part.PrimaryPart.Size or particle.part.Size
				local raycastDistance = self.collisionRange or particleSize * 1.15

				local raycastDirections = {
					(Vector3.new(1, 0, 0)).Unit,
					(Vector3.new(-1, 0, 0)).Unit,
					(Vector3.new(0, 1, 0)).Unit,
					(Vector3.new(0, -1, 0)).Unit,
					(Vector3.new(0, 0, 1)).Unit,
					(Vector3.new(0, 0, -1)).Unit,
				}

				for _, rayDir in ipairs(raycastDirections) do
					local rayOrigin = originalPosition + rayDir * (particleSize / 2)
					local raycastResult = checkCollision(rayOrigin, direction, raycastDistance)

					if raycastResult then
						local hitPart = raycastResult.Instance
						if hitPart.CanCollide and hitPart.Transparency < 1 then
							collisionFound = true
							local hitDistance = (raycastResult.Position - rayOrigin).Magnitude
							if hitDistance < closestHitDistance then
								closestHitDistance = hitDistance
								closestHitNormal = raycastResult.Normal
							end
						end
					end
				end

				if not particle.frozen then
					if collisionFound and closestHitNormal then
						local collisionPoint = originalPosition + direction * closestHitDistance
						local newPosition = collisionPoint - direction * 0.01 + Vector3.new(math.random() * 0.02 - 0.01, math.random() * 0.02 - 0.01, math.random() * 0.02 - 0.01)

						if self.particlesAreSolid then
							particle.velocity = particle.velocity - 2 * closestHitNormal * particle.velocity:Dot(closestHitNormal)
						else
							local tangent = particle.velocity - closestHitNormal * particle.velocity:Dot(closestHitNormal)
							local randomSpread = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit
							particle.velocity = tangent + randomSpread * particle.velocity.Magnitude * 0.5
						end

						if particle.model then
							particle.part:SetPrimaryPartCFrame(particle.part.PrimaryPart.CFrame:Lerp(CFrame.new(newPosition, newPosition + particle.part.PrimaryPart.CFrame.LookVector), 0.5))
						else
							particle.part.Position = particle.part.Position:Lerp(newPosition, 0.5)
						end
						particle.velocity = particle.velocity * (1 - self.drag * dt)

						if particle.velocity.Magnitude > 1 and self.onCollision then
							self.onCollision(particle.part, particle.velocity.Magnitude)
						end
					else
						if particle.model then
							particle.part:SetPrimaryPartCFrame(particle.part.PrimaryPart.CFrame + particle.velocity * dt)
						else
							particle.part.Position = targetPosition
						end
					end
				end
			else
				if not particle.frozen then
					if particle.model then
						particle.part:SetPrimaryPartCFrame(particle.part.PrimaryPart.CFrame + particle.velocity * dt)
					else
						particle.part.Position = particle.part.Position + particle.velocity * dt
					end
				end
			end

			if self.audioReactive then
				local loudness = 0
				local lastLoudness = self.lastLoudness or 0
				if self.audioReactive:IsA("Sound") and self.audioReactive.Playing then
					loudness = self.audioReactive.PlaybackLoudness / 10
					if math.abs(loudness - lastLoudness) >= self.beatDetectionThreshold then
						if self.OnBeat then
							self.OnBeat(particle.part)
						end
					end
					self.lastLoudness = loudness
				end
				if self.audioInfluencedColor then
					if self.audioReactive:IsA("Sound") and self.audioReactive.Playing then
						if typeof(self.color) == "ColorSequence" then
							if not infod3 then
								print("⚠️ VortexFX: ColorSequence is not compatible with AudioInfluencedColor, please use a Color3 only. ⚠️")
								infod3 = true
							end
						else
							local hueShift = self.audioReactive.PlaybackLoudness / 100 * self.hueShift

							if particle.model then
								if not particle.originalColors then
									particle.originalColors = {}
								end

								for _, p in ipairs(particle.part:GetDescendants()) do
									if p:IsA("BasePart") then
										if not particle.originalColors[p] then
											particle.originalColors[p] = p.Color
										end

										local originalColor = particle.originalColors[p]
										local h, s, v = originalColor:ToHSV()
										local newColor = Color3.fromHSV((h + hueShift) % 1, s, v)

										if particle.audioIndependentColor and particle.initialAudioColor then
											p.Color = particle.initialAudioColor
										else
											p.Color = newColor
										end
									end
								end
							else
								local originalColor = particle.originalColor
								local h, s, v = originalColor:ToHSV()
								local newColor = Color3.fromHSV((h + hueShift) % 1, s, v)

								if self.keepOriginalColors then
									particle.originalColor = particle.originalColor or particle.part.Color
								end

								if particle.audioIndependentColor and particle.initialAudioColor then
									particle.part.Color = particle.initialAudioColor
								else
									particle.part.Color = newColor
								end
							end
						end
					end
				end

				if self.audioInfluencedSpeed and not particle.audioIndependentSpeed then
					local loudness = self.audioReactive and self.audioReactive:IsA("Sound") and self.audioReactive.Playing and self.audioReactive.PlaybackLoudness / 100 or 0
					particle.velocity = particle.velocity.Unit * (particle.initialSpeed * (1 + (self.audioMultiplierSpeed - 1) * loudness))
				elseif particle.audioIndependentSpeed and particle.initialAudioSpeed then
					particle.velocity = particle.velocity.Unit * particle.initialAudioSpeed * self.audioMultiplierSpeed
				end

				if self.audioInfluencedSize then
					if self.audioInfluencedSize and not particle.audioIndependentSize then
						local SF = (self.audioReactive.PlaybackLoudness / 200) * self.audioMultiplierSize
						if SF <= 0 then
							SF = 0.01
						end
						if particle.model then
							particle.part:ScaleTo(particle.originalSize * SF)
						else
							local newSize = particle.originalSize * SF
							if typeof(particle.originalSize) == "number" then
								newSize = Vector3.new(newSize, newSize, newSize)
							end
							particle.part.Size = newSize
						end
					elseif particle.audioIndependentSize and particle.initialAudioSize then
						if particle.initialAudioSize.Magnitude <= 0 then
							particle.initialAudioSize = Vector3.new(0.01, 0.01, 0.01)
						end
						if particle.model then
							particle.part:ScaleTo(particle.initialAudioSize * self.audioMultiplierSize)
						else
							particle.part.Size = particle.initialAudioSize * self.audioMultiplierSize
						end
					end
				end
			end
			if particle.flipbookValid then
				particle.flipbookTime = particle.flipbookTime + dt

				if particle.flipbookTime >= particle.flipbookFrameDuration then
					particle.flipbookTime = particle.flipbookTime - particle.flipbookFrameDuration

					if self.flipbookMode == Enum.ParticleFlipbookMode.Loop then
						particle.flipbookFrame = (particle.flipbookFrame % particle.totalFrames) + 1
					elseif self.flipbookMode == Enum.ParticleFlipbookMode.PingPong then
						local direction = particle.flipbookDirection or 1
						if particle.flipbookFrame == particle.totalFrames then
							direction = -1
						elseif particle.flipbookFrame == 1 then
							direction = 1
						end
						particle.flipbookFrame = particle.flipbookFrame + direction
						particle.flipbookDirection = direction
					elseif self.flipbookMode == Enum.ParticleFlipbookMode.Random then
						particle.flipbookFrame = math.random(1, particle.totalFrames)
					elseif self.flipbookMode == Enum.ParticleFlipbookMode.OneShot then
						particle.flipbookFrame = math.min(particle.flipbookFrame + 1, particle.totalFrames)
					end

					local frameData = self.flipbook[particle.flipbookFrame]
					if frameData then
						if frameData.MeshId then
							particle.specialMesh.MeshId = frameData.MeshId
						end
						if frameData.TextureId then
							particle.specialMesh.TextureId = frameData.TextureId
						end
					end
				end
			end
			
			if self.Attractor then
				for _, attractor in ipairs(attractors) do
					local attractorPosition
					if attractor:IsA("Attachment") then
						attractorPosition = attractor.WorldPosition
					elseif attractor:IsA("BasePart") then
						attractorPosition = attractor.Position
					else
						continue
					end

					local particlePosition = particle.model and particle.part.PrimaryPart.Position or particle.part.Position
					local distance = (attractorPosition - particlePosition).Magnitude

					if distance <= self.AttractorRange then
						local intensity = (self.AttractorRange - distance) / self.AttractorRange
						local easingValue = TweenService:GetValue(intensity, self.AttractorStyle, Enum.EasingDirection.In)
						local direction = (attractorPosition - particlePosition).Unit
						particle.velocity = particle.velocity + direction * easingValue * dt * self.AttractorIntensity
					end
				end
			end
			if self.Repulsor then
				for _, repulsor in ipairs(repulsors) do
					local repulsorPosition
					if repulsor:IsA("Attachment") then
						repulsorPosition = repulsor.WorldPosition
					elseif repulsor:IsA("BasePart") then
						repulsorPosition = repulsor.Position
					else
						continue
					end

					local particlePosition = particle.model and particle.part.PrimaryPart.Position or particle.part.Position
					local distance = (repulsorPosition - particlePosition).Magnitude

					if distance <= self.RepulsorRange then
						local intensity = (self.RepulsorRange - distance) / self.RepulsorRange
						local easingValue = TweenService:GetValue(intensity, self.RepulsorStyle, Enum.EasingDirection.In)
						local direction = (particlePosition - repulsorPosition).Unit
						particle.velocity = particle.velocity + direction * easingValue * dt * self.RepulsorIntensity
					end
				end
			end
		end
	end)
	--end)
	--if result then
	--	warn(result)
	--end
end

function VortexFX:CalculateEmissionPoint()
	if self.adornee:IsA("BasePart") then
		local rcip = self:RCIP(self.adornee, "EmissionShape")
		return rcip
	else
		return self.adornee.WorldPosition
	end
end


function VortexFX:EmitParticle(amount)
	local S_, F_ = CallV(function()
		if not amount then amount = 1 end
		for i = 1, amount do
			if #self.particles >= self.maximumParticleCount or self.limitedparticles then
				return
			end
			local part
			local originalSize
			local model
			local meshpart
			if self.referenceObject and self.referenceObject ~= self.adornee then
				if self.referenceObject:IsA("Model") then
					if self.referenceObject.Archivable == false then
						self.referenceObject.Archivable = true
					end
					part = self.referenceObject:Clone()
					if self.referenceObject.PrimaryPart then
						originalSize = self.referenceObject:GetExtentsSize()
					end
				else
					part = self.referenceObject:Clone()
					originalSize = part.Size
				end
			else
				if not self.ParticleFolder then
					if not workspace:FindFirstChild("VortexFXCache") then
						self.ParticleFolder = Instance.new("Folder")
						self.ParticleFolder.Name = "VortexFXCache"
						self.ParticleFolder.Parent = workspace
					else
						self.ParticleFolder = workspace:FindFirstChild("VortexFXCache")
					end
				end
				part = self.objectCache:GetPart()
				part.Shape = self.shape
				if typeof(self.size) == "NumberSequence" then
					originalSize = Vector3.new(
						self.size.Keypoints[1].Value,
						self.size.Keypoints[1].Value,
						self.size.Keypoints[1].Value
					)
				elseif typeof(self.size) == "Vector3" then
					originalSize = Vector3.new(
						self.size.X,
						self.size.Y,
						self.size.Z
					)
				else
					originalSize = Vector3.new(
						self.size,
						self.size,
						self.size
					)
				end
			end

			if part:IsA("Model") then
				model = true
				meshpart = false
			elseif part:IsA("MeshPart") then
				model = false
				meshpart = true
			else
				model = false
				meshpart = false
			end

			self.activeParts[part] = true

			if model then
				for _, obj in pairs(part:GetDescendants()) do
					if obj:IsA("BasePart") then
						obj.Anchored = true
						obj.CanCollide = self.canCollide or false
						obj.CastShadow = self.castShadow or false
					elseif obj:IsA("Script") or obj:IsA("LocalScript") then
						obj:Destroy()
					end
				end
			else
				part.Anchored = true
				part.CanCollide = self.canCollide or false
				part.CastShadow = self.castShadow or false
				for _, obj in pairs(part:GetDescendants()) do
					if obj:IsA("Script") or obj:IsA("LocalScript") then
						obj:Destroy()
					end
				end
			end

			if model then
				for _, obj in pairs(part:GetDescendants()) do
					if obj:IsA("BasePart") then
						if not self.keepOriginalMaterials then
							obj.Material = self.material
						end
					end
				end
			else
				if not self.keepOriginalMaterials then
					part.Material = self.material
				end
			end
			
			local flipbookValid = self.flipbook and typeof(self.flipbook) == "table" and next(self.flipbook) ~= nil
			local emissionPoint = self:CalculateEmissionPoint()
			local direction = typeof(self.emissionDirection) == "EnumItem" and Vector3.FromNormalId(self.emissionDirection)
			direction = (self.adornee:IsA("BasePart") and self.adornee.CFrame:VectorToWorldSpace(direction)) or (self.adornee:IsA("Attachment") and self.adornee.WorldCFrame:VectorToWorldSpace(direction))

			local spreadX = math.rad(math.random(-self.spreadAngle.X, self.spreadAngle.X))
			local spreadY = math.rad(math.random(-self.spreadAngle.Y, self.spreadAngle.Y))
			local spreadZ = math.rad(math.random(-self.spreadAngle.Z, self.spreadAngle.Z))
			direction = CFrame.fromOrientation(spreadX, spreadY, spreadZ) * direction

			local lifetime = typeof(self.lifetime) == "NumberRange" and 
				(self.lifetime.Min + math.random() * (self.lifetime.Max - self.lifetime.Min)) or self.lifetime

			local speed = typeof(self.speed) == "NumberRange" and 
				(self.speed.Min + math.random() * (self.speed.Max - self.speed.Min)) or self.speed

			local loudness = self.audioReactive and self.audioReactive:IsA("Sound") and self.audioReactive.Playing and self.audioReactive.PlaybackLoudness / 100 or 0
			local adjustedSpeed = speed * (1 + (self.audioMultiplierSpeed - 1) * loudness)
			local initialVelocity = direction * adjustedSpeed
			if self.velocityInheritance > 0 and self.velocityInheritor then
				local adorneeVelocity = Vector3.new(0, 0, 0)
				if self.velocityInheritor:IsA("BasePart") then
					adorneeVelocity = self.velocityInheritor.AssemblyLinearVelocity
				elseif self.velocityInheritor:IsA("Attachment") then
					adorneeVelocity = self.velocityInheritor.Parent.AssemblyLinearVelocity
				end
				initialVelocity = initialVelocity + (adorneeVelocity * self.velocityInheritance)
			end
			if self.audioReactive and self.audioReactive:IsA("Sound") and self.audioReactive.Playing and self.audioInfluencedSpeed then
				initialVelocity = initialVelocity * loudness * self.audioMultiplierSpeed
			end
			local audioSizeMulti = self.audioSizeMultiplier
			local audioSpeedMulti = self.audioSpeedMultiplier
			local initialColor = typeof(self.color) == "ColorSequence" and self.color.Keypoints[1].Value or self.color
			local initialAudioColor
			if self.audioReactive and self.audioReactive:IsA("Sound") and self.audioReactive.Playing and self.audioInfluencedColor then
				local hueShift = self.audioReactive.PlaybackLoudness / 100 * self.hueShift
				local h, s, v = initialColor:ToHSV()
				initialAudioColor = Color3.fromHSV((h + hueShift) % 1, s, v)
			else
				initialAudioColor = initialColor
			end
			local initialRotation
			if not self.cloneAdorneeRotation then
				if typeof(self.rotation) == "Vector3" then
					initialRotation = self.rotation
				elseif typeof(self.rotation) == "table" then
					initialRotation = Vector3.new(
						randomInRange(self.rotation[1]),
						randomInRange(self.rotation[2]),
						randomInRange(self.rotation[3])
					)
				elseif typeof(self.rotation) == "CFrame" then
					local x, y, z = self.rotation:ToEulerAnglesXYZ()
					initialRotation = Vector3.new(math.deg(x), math.deg(y), math.deg(z))
				end
			else
				initialRotation = self.adornee.Orientation
			end

			local rotationSpeed
			if typeof(self.rotationSpeed) == "Vector3" then
				rotationSpeed = self.rotationSpeed
			elseif typeof(self.rotationSpeed) == "table" then
				rotationSpeed = Vector3.new(
					randomInRange(self.rotationSpeed[1]),
					randomInRange(self.rotationSpeed[2]),
					randomInRange(self.rotationSpeed[3])
				)
			end
			local particle = {
				part = part,
				age = 0,
				randomColor = Color3.fromRGB(math.random(10, 255), math.random(10, 255), math.random(10, 255)),
				lifetime = lifetime,
				model = model,
				meshpart = meshpart,
				velocity = initialVelocity,
				rotation = initialRotation,
				rotSpeed = rotationSpeed,
				initialOffset = emissionPoint - self.adornee.Position,
				originalSize = originalSize,
				halfLifeTriggered = false,
				audioColorSet = false,
				initialColor = initialColor,
				initialSpeed = adjustedSpeed,
				audioIndependentSpeed = self.audioIndependentSpeed,
				audioIndependentSize = self.audioIndependentSize,
				audioIndependentColor = self.audioIndependentColor,
				initialAudioSpeed = self.audioIndependentSpeed and initialVelocity.Magnitude or nil,
				initialAudioSize = self.audioIndependentSize and originalSize * self.audioReactive.PlaybackLoudness / 200 or nil,
				initialAudioColor = self.audioIndependentColor and initialAudioColor or nil,
				currentVertexIndex = 1,
				instability = typeof(self.instability) == "NumberRange" and randomInRange(self.instability) or self.instability,
				instabilityIntensity = typeof(self.instabilityIntensity) == "NumberRange" and randomInRange(self.instabilityIntensity) or self.instabilityIntensity,
				lastJitterTime = 0,
				currentJitterOffset = Vector3.new(0, 0, 0),
				targetJitterOffset = Vector3.new(0, 0, 0),
				isHeart = false,
				group = nil,
				raycastvisualizer = nil
			}
			particle.part.CollisionGroup = self.CollisionGroup or "Default"
			particle.raycastvisualizer = CastVisuals.new(Color3.fromRGB(82, 255, 189), workspace, 6, part)
			particle.part:AddTag("Particle")
			if self.Grouped then
				if self.totalGroupsCreated < (self.GroupAmount + 1) then
					if self.currentGroupParticleCount == 0 then
						local group = {
							heart = particle,
							particles = {},
						}
						particle.isHeart = true
						particle.part.Name = particle.part.Name .. "_heart"
						group.particles[#group.particles + 1] = particle
						self.groups[self.totalGroupsCreated + 1] = group
						self.totalGroupsCreated = self.totalGroupsCreated + 1
					else
						local group = self.groups[self.currentGroup]
						particle.isHeart = false
						group.particles[#group.particles + 1] = particle
					end
					self.currentGroupParticleCount = self.currentGroupParticleCount + 1
					particle.group = self.groups[self.currentGroup]
					if self.currentGroupParticleCount == self.ParticlesPerGroup then
						self.currentGroup = self.currentGroup + 1
						self.currentGroupParticleCount = 0
					end
				else
					particle.isHeart = false
					particle.group = nil
				end
			else
				particle.isHeart = false
				particle.group = nil
			end
			if particle.model then
				part:SetPrimaryPartCFrame(CFrame.new(emissionPoint) * CFrame.fromEulerAnglesXYZ(math.rad(particle.rotation.X), math.rad(particle.rotation.Y), math.rad(particle.rotation.Z)))
			else
				local rotationCFrame
				if typeof(self.rotation) == "CFrame" then
					rotationCFrame = self.rotation
				else
					rotationCFrame = CFrame.fromEulerAnglesXYZ(math.rad(particle.rotation.X), math.rad(particle.rotation.Y), math.rad(particle.rotation.Z))
				end

				part.CFrame = CFrame.new(emissionPoint) * rotationCFrame
			end
			if self.GroupBehavior == "Orbit" then
				particle.orbitAngle = math.random() * 2 * math.pi
			end
			if particle.meshpart and self.referenceObject and self.flipbook ~= nil then
				print("⚠️ VortexFX: Flipbook is not compatible with MeshPart reference objects or models, please set your reference object to a BasePart ⚠️")
				flipbookValid = false
			end

			if flipbookValid then
				local specialMesh = Instance.new("SpecialMesh")
				specialMesh.Parent = part
				local totalFrames = #self.flipbook
				local startFrame = self.flipbookStartRandom and math.random(1, totalFrames) or 1
				local frameDuration = 1 / (typeof(self.flipbookFrameRate) == "NumberRange" and randomInRange(self.flipbookFrameRate) or self.flipbookFrameRate)
				particle.flipbookValid = true
				particle.flipbookFrame = startFrame
				particle.flipbookTime = 0
				particle.flipbookFrameDuration = frameDuration
				particle.totalFrames = totalFrames
				particle.specialMesh = specialMesh

				local frameData = self.flipbook["Frame" .. startFrame]
				if frameData then
					specialMesh.MeshId = frameData.MeshId
					specialMesh.TextureId = frameData.TextureId
				end

				if self.flipbookMode == Enum.ParticleFlipbookMode.OneShot then
					particle.flipbookFrameDuration = particle.lifetime / totalFrames
				end
			end

			if not self.ParticleFolder then
				self.ParticleFolder = workspace:FindFirstChild("VortexFXCache")
				if not self.ParticleFolder then
					self.ParticleFolder = Instance.new("Folder")
					self.ParticleFolder.Name = "VortexFXCache"
					self.ParticleFolder.Parent = workspace
				end
			end
			if particle.model then
				part:SetPrimaryPartCFrame(CFrame.new(emissionPoint))
			else
				part.Position = emissionPoint
			end
			part.Parent = self.ParticleFolder

			if particle.model then
				local primaryPartCFrame = CFrame.new(emissionPoint) * CFrame.fromEulerAnglesXYZ(math.rad(particle.rotation.X), math.rad(particle.rotation.Y), math.rad(particle.rotation.Z))
				part:SetPrimaryPartCFrame(primaryPartCFrame)
			else
				part.CFrame = CFrame.new(emissionPoint) * CFrame.fromEulerAnglesXYZ(math.rad(particle.rotation.X), math.rad(particle.rotation.Y), math.rad(particle.rotation.Z))
			end

			if self.OnSpawn then
				self.OnSpawn(particle.part)
			end
			if not self.keepOriginalColors then
				particle.originalColor = typeof(self.color) == "ColorSequence" and self.color or Color3.new(self.color.R, self.color.G, self.color.B)
			end
			table.insert(self.particles, particle)
		end
	end)
end

function VortexFX:Start()
	local S_, F_ = CallV(function()
		self.enabled = true
		self.lastEmitTime = 0
		local interval = 1 / self.frameRate
		local tslu = 0
		RunService:BindToRenderStep("VortexFX_" .. tostring(self), Enum.RenderPriority.Camera.Value, function(dt)
			if self.adaptiveFrameRate then
				local camera = workspace.CurrentCamera
				local adorneepos = self.adornee:IsA("BasePart") and self.adornee.Position or self.adornee.WorldPosition
				local distance = (adorneepos - camera.CFrame.Position).Magnitude
				local distancefactor = math.clamp((distance - 100) / 500, 0, 1)
				local countfactor = math.min(#self.particles / 1000, 5)
				local framerate = self.frameRate - (distancefactor * 30) - (countfactor * 5)
				interval = 1 / math.max(5, framerate)
			end
			tslu = tslu + dt
			if tslu >= interval then
				self:Update(tslu)
				tslu = 0
			end
		end)

		if RunService:IsClient() then
			if self.focusAware then
				UserInputService.WindowFocusReleased:Connect(function()
					self.focused = false
					if self.aggressiveCullingEnabled and not self.aggressiveculled then
						self.aggressiveculled = true
					end
				end)

				UserInputService.WindowFocused:Connect(function()
					self.focused = true
					if self.aggressiveCullingEnabled and self.aggressiveculled then
						self.aggressiveculled = false
						print(self.aggressiveculled)
					end
				end)
			end

			cullingconnection = RunService.PreRender:Connect(function()
				local camera = workspace.CurrentCamera
				if camera and self.adornee and self.focused then
					local function isVisible(part)
						local ppos = part:IsA("Attachment") and part.WorldPosition or part.Position
						local psize = part:IsA("Attachment") and part.Parent.Size or part.Size
						local offset = self.cullingExtentsOffset
						local corners = {
							ppos + Vector3.new(psize.X, psize.Y, psize.Z) / 2 + offset,
							ppos + Vector3.new(-psize.X, psize.Y, psize.Z) / 2 + offset,
							ppos + Vector3.new(psize.X, -psize.Y, psize.Z) / 2 + offset,
							ppos + Vector3.new(psize.X, psize.Y, -psize.Z) / 2 + offset,
							ppos + Vector3.new(-psize.X, -psize.Y, psize.Z) / 2 + offset,
							ppos + Vector3.new(psize.X, -psize.Y, -psize.Z) / 2 + offset,
							ppos + Vector3.new(-psize.X, psize.Y, -psize.Z) / 2 + offset,
							ppos + Vector3.new(-psize.X, -psize.Y, -psize.Z) / 2 + offset,
						}
						for _, corner in ipairs(corners) do
							local _, visible = camera:WorldToViewportPoint(corner)
							if visible then return true end
						end
						return false
					end

					local adorneepos = self.adornee:IsA("BasePart") and self.adornee.Position or self.adornee.WorldPosition
					local visible = isVisible(self.adornee)
					local distance = (adorneepos - camera.CFrame.Position).Magnitude

					if not infod2 then infod2 = true end

					if self.cullingEnabled and not self.aggressiveCullingEnabled then
						self.culled = not visible
					end

					if self.aggressiveCullingEnabled then
						self.aggressiveculled = not visible
					end

					if distance <= self.renderDistance then
						if self.aggressiveCullingEnabled and visible then
							self.aggressiveculled = false
						else
							self.rendering = true
						end
					else
						if self.aggressiveCullingEnabled then
							self.aggressiveculled = true
						else
							self.rendering = false
						end
					end

					if self.adaptiveParticleLimits then
						local distanceRatio = math.clamp((self.renderDistance - distance) / self.renderDistance, 0, 1)
						self.currentMaxParticles = math.floor(self.minimumParticleCount + distanceRatio * (self.maximumParticleCount - self.minimumParticleCount))
						self.limitedparticles = #self.particles > self.currentMaxParticles
					end
				end
			end)
		end
	end)
end

function VortexFX:Stop()
	local S_, F_ = CallV(function()
		self.enabled = false
		cullingconnection = nil
	end)
end

function VortexFX:Kill()
	local S_, F_ = CallV(function()
		if self.EmitterID ~= "Default" then
			emitterIDs[self.EmitterID] = nil
		end

		self:Stop()
		if not self.referenceObject and not self.referenceObject:IsA("Model") then
			for _, particle in ipairs(self.particles) do
				self.objectCache:ReturnPart(particle.part)
			end
			self.particles = {}
			self.objectCache:Dispose()
		end
	end)
end

function VortexFX:FreezeParticle(particlePart)
	local S_, F_ = CallV(function()
		for _, particle in ipairs(self.particles) do
			if particle.part == particlePart then
				particle.velocity = Vector3.new(0, 0, 0)
				particle.rotSpeed = Vector3.new(0, 0, 0)
				particle.frozen = true
				break
			end
		end
	end)
end

function VortexFX:UnfreezeParticle(particlePart)
	local S_, F_ = CallV(function()
		for _, particle in ipairs(self.particles) do
			if particle.part == particlePart then
				particle.frozen = false
				particle.rotSpeed = Vector3.new(
					randomInRange(self.rotationSpeed[1]),
					randomInRange(self.rotationSpeed[2]),
					randomInRange(self.rotationSpeed[3])
				)
				break
			end
		end
	end)
end

function VortexFX:GetActiveParticlesCount()
	return #self.particles
end

function VortexFX:ChangeParticleProperty(particlePart, property, value)
	local S_, F_ = CallV(function()
		for _, particle in ipairs(self.particles) do
			if particle.part == particlePart then
				if particle[property] ~= nil then
					particle[property] = value
				end
				break
			end
		end
	end)
end

function VortexFX:DestroyParticle(particlePart)
	local S_, F_ = CallV(function()
		for i, particle in ipairs(self.particles) do
			if particle.part == particlePart then
				if self.referenceObject then
					particle.part:Destroy()
				else
					self.objectCache:ReturnPart(particle.part)
				end
				table.remove(self.particles, i)
				break
			end
		end
	end)
end

function VortexFX:SetParticlePosition(particlePart, newPosition)
	local S_, F_ = CallV(function()
		for _, particle in ipairs(self.particles) do
			if particle.part == particlePart then
				if particle.model then
					particle.part:SetPrimaryPartCFrame(CFrame.new(newPosition) * CFrame.fromEulerAnglesXYZ(math.rad(particle.rotation.X), math.rad(particle.rotation.Y), math.rad(particle.rotation.Z)))
				else
					particle.part.Position = newPosition
				end
				particle.initialOffset = newPosition - self.adornee.Position
				break
			end
		end
	end)
end

function VortexFX:SetParticleOrientation(particlePart, newOrientation)
	local S_, F_ = CallV(function()
		for _, particle in ipairs(self.particles) do
			if particle.part == particlePart then
				if particle.model then
					particle.part:SetPrimaryPartCFrame(CFrame.new(particle.part.PrimaryPart.Position) * CFrame.fromEulerAnglesXYZ(math.rad(newOrientation.X), math.rad(newOrientation.Y), math.rad(newOrientation.Z)))
				else
					if typeof(newOrientation) == "CFrame" then
						particle.part.Orientation = newOrientation
					end
				end
				particle.rotation = newOrientation
				break
			end
		end
	end)
end


function VortexFX:ResetRotation(particlePart, resetX, resetY, resetZ, smoothset)
	local S_, F_ = CallV(function()
		for _, particle in ipairs(self.particles) do
			if particle.part == particlePart then
				local currentRotation = particle.rotation
				particle.rotation = Vector3.new(
					resetX and 0 or currentRotation.X,
					resetY and 0 or currentRotation.Y,
					resetZ and 0 or currentRotation.Z
				)

				local targetCFrame = CFrame.new(particle.part.Position) * CFrame.fromEulerAnglesXYZ(math.rad(particle.rotation.X), math.rad(particle.rotation.Y), math.rad(particle.rotation.Z))

				if smoothset then
					game:GetService("TweenService"):Create(particle.model and particle.part.PrimaryPart or particle.part, TweenInfo.new(0.5), {CFrame = targetCFrame}):Play()
				else
					if particle.model then
						particle.part:SetPrimaryPartCFrame(targetCFrame)
					else
						particle.part.CFrame = targetCFrame
					end
				end

				break
			end
		end
	end)
end

return VortexFX