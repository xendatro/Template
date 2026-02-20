# Roblox Game Template Architecture

This document describes the architecture, patterns, and conventions used in this Roblox game template for LLM reference.


---

## Project Structure

```
Template/
├── ReplicatedStorage/          # Client-accessible resources
│   ├── Classes/                # Shared OOP classes (client-side)
│   ├── Configs/                # Shared configuration modules
│   ├── Services/               # Client-side singleton services
│   ├── Modules/                # Client-side utility modules
│   │   └── Tagger.luau        # Client tag listener setup
│   ├── Frameworks/             # Third-party frameworks
│   │   └── xenterface/        # UI framework (see XenterFace section)
│   ├── Communication/          # RemoteEvents/RemoteFunctions
│   └── Sounds/                 # Sound assets
│
├── ServerStorage/              # Server-only resources
│   ├── Classes/                # Server-side OOP classes
│   ├── Configs/                # Server configuration modules
│   ├── Services/               # Server-side singleton services
│   └── Modules/                # Server-side utility modules
│       └── Tagger.luau        # Server tag listener setup
│
├── ServerScriptService/
│   └── Init.legacy.luau       # Server initialization script
│
└── StarterPlayer/
    └── StarterPlayerScripts/
        └── Init.local.luau    # Client initialization script
```

---

## Initialization System

### Server Initialization (`ServerScriptService/Init.legacy.luau`)
```lua
-- 1. Auto-require all services
for _, service in game.ServerStorage.Services:GetChildren() do
    require(service)
end

-- 2. Initialize tag listeners
require(game.ServerStorage.Modules.Tagger)()

-- 3. Game-specific setup (as needed)
```

### Client Initialization (`StarterPlayerScripts/Init.local.luau`)
```lua
-- 1. Auto-require all services
for _, service in game:GetService("ReplicatedStorage").Services:GetChildren() do
    require(service)
end

-- 2. Initialize tag listeners
require(game:GetService("ReplicatedStorage").Modules.Tagger)()
```

**Key Points:**
- Services are auto-loaded at startup (client or server)
- Tag listeners are initialized after services are loaded
- The Tagger modules set up CollectionService tag listeners for class instantiation

---

## Services Pattern

Services are **singleton modules** that provide utility functions. They are stateless or maintain internal state but are never instantiated.

### Service Syntax
```lua
local ServiceName = {}

local InternalState = {} -- Optional internal cache/state

-- Public methods use colon syntax but don't modify 'self' like OOP
function ServiceName:MethodName(param1: type, param2: type): returnType
    -- Implementation
end

-- Initialize connections (if needed)
game:GetService("Players").PlayerAdded:Connect(function(player)
    -- Handle event
end)

return ServiceName
```

### Service Examples
- **AudioService**: Play 2D/3D sounds
- **BadgeService**: Award badges, check ownership
- **ClickEffectService**: Emit 2D particles at mouse/GUI positions (uses Emitter2D plugin)
- **DataSaveService**: Manage player profiles (wraps ProfileService)
- **TagService**: Core tag listener management (both client/server)

### Service Conventions
- Services are **never** instantiated with `.new()`
- Services are required once and provide functions via module table
- Services may set up listeners in their module body (outside functions)
- Services should validate inputs and provide helpful warnings

### ClickEffectService (Client-Side)

**Purpose**: Emits 2D particle effects at mouse or GUI positions using the Emitter2D plugin. **Auto-initializes** on game start with click/tap detection.

**Location**: `ReplicatedStorage/Services/ClickEffectService.luau`

**Config**: `ReplicatedStorage/Configs/ClickEffectConfig.luau`

**Dependencies**:
- Emitter2D plugin in StarterGui.MouseGui.Mouse.Emitter
- Uses the Emit bindable event from the Emitter2D configuration

**Auto-Initialization**: ✅ **YES** - Automatically sets up listeners for:
- Desktop: Mouse clicks (UserInputService.InputBegan with MouseButton1)
- Mobile: Touch taps (UserInputService.TouchTap)
- Respects `gameProcessed` to avoid emitting on UI interactions

**API:**
```lua
local ClickEffectService = require(ReplicatedStorage.Services.ClickEffectService)

-- Enable/disable effects at runtime
ClickEffectService:Enable()
ClickEffectService:Disable()

-- Manually emit particles at the current mouse position
ClickEffectService:EmitAtMouse()

-- Manually emit particles at a specific GUI position
ClickEffectService:EmitAtPosition(Vector2.new(500, 300))

-- Update configuration at runtime
ClickEffectService:UpdateConfig("EmitCount", 10)
ClickEffectService:UpdateConfig("Enabled", false) -- Disable auto-emit

-- Get current configuration
local config = ClickEffectService:GetConfig()
print(config.EmitCount) -- 4 (default)
print(config.Enabled) -- true (default)
```

**Code Configuration** (in ClickEffectConfig):
- `Enabled` - Enable/disable automatic click effects (default: true)
- `EmitCount` - Number of particles per emission (default: 4)

**Visual Configuration** (in Studio):
Configure particle appearance directly in the Emitter2D attributes at `StarterGui.MouseGui.Mouse.Emitter`:
- Texture, Color, Size, Speed, Lifetime, Rotation, Acceleration, Drag, Scale, Transparency, SpreadAngle, etc.
- All Emitter2D properties are available as attributes in the Configuration instance

**No Setup Required!** The service automatically starts when the game loads (via Init.local.luau). Click effects will work immediately on both desktop and mobile.

**To disable click effects:**
```lua
local ClickEffectService = require(game.ReplicatedStorage.Services.ClickEffectService)
ClickEffectService:Disable()
```

**To toggle based on game state:**
```lua
-- Disable during cutscenes, menus, etc.
game:GetService("ReplicatedStorage").Events.CutsceneStarted:Connect(function()
    ClickEffectService:Disable()
end)

game:GetService("ReplicatedStorage").Events.CutsceneEnded:Connect(function()
    ClickEffectService:Enable()
end)
```

**Technical Note**: The service uses `task.wait()` after setting the GUI position to ensure it's rendered before particles spawn. This prevents timing issues where particles would appear at the previous frame's position.

---

## Classes Pattern

Classes are **OOP modules** that use metatables for instantiation. They represent individual objects/entities.

### Class Syntax
```lua
local ClassName = {}
ClassName.__index = ClassName

-- Optional: Set up inheritance
-- setmetatable(ClassName, ParentClass)

-- Private function (not attached to metatable)
local function setupConnections(self)
    self.Connections = {}
    -- Set up event connections
    table.insert(self.Connections, instance.Event:Connect(function()
        -- Handler
    end))
end

-- Constructor
function ClassName.new(instance: Instance, ...)
    local self = setmetatable({}, ClassName)

    -- Initialize properties
    self.Instance = instance
    self.Connections = {}

    -- Setup
    setupConnections(self)

    return self
end

-- Instance methods use colon syntax
function ClassName:MethodName()
    -- Can access self properties
end

-- Cleanup method (required for tag-instantiated classes)
function ClassName:Destroy() -- or :Disconnect()
    if self.Instance then
        self.Instance:Destroy()
    end
    for _, connection in self.Connections do
        connection:Disconnect()
    end
end

return ClassName
```

### Class Conventions
- Always use `.__index` metatable pattern
- Constructor must be named `.new()`
- Store RBXScriptConnections in `self.Connections = {}`
- Always implement `:Destroy()` or `:Disconnect()` for cleanup
- First parameter of `.new()` is typically the instance being managed
- Classes may inherit from other classes using `setmetatable(Class, Parent)`

---

## Configs Pattern

Configs are simple modules that return configuration data tables.

### Config Syntax
```lua
-- Simple array config
local BadgeConfigs = {
    123456789,
    987654321,
}

return BadgeConfigs
```

```lua
-- Dictionary config
return {
    KeyName = "value",
    AnotherKey = 42,
    NestedTable = {
        SubKey = true
    }
}
```

### Config Conventions
- Configs are pure data (no functions or logic)
- Used by Services to configure behavior
- Examples: `BadgeConfigs`, `GamepassConfigs`, `DevProductConfigs`

---

## Tagger System

The **Tagger System** is the core architecture for instantiating classes based on CollectionService tags.

### How It Works

1. **TagService** (`ReplicatedStorage/Services/TagService.luau`):
   - Singleton service that manages tag listeners
   - Uses CollectionService to detect when tags are added/removed from instances
   - Calls `apply` function when tag is detected → instantiates class
   - Calls `unapply` function when tag is removed or instance destroyed → cleanup

2. **Tagger Modules** (`*/Modules/Tagger.luau`):
   - Located in both ReplicatedStorage and ServerStorage
   - Called during initialization
   - Sets up all tag listeners for that context (client/server)

### TagService API

```lua
-- Listen for a tag
TagService:Listen(
    tag: string,                                    -- Tag name to listen for
    apply: (instance: Instance) -> any,             -- Called when tag added (usually Class.new)
    unapply: (instance: Instance, data: any) -> nil,-- Called when tag removed (usually cleanup)
    ancestor: Instance                              -- Only listen within this ancestor (workspace, PlayerGui, etc.)
)

-- Stop listening for a tag
TagService:Unlisten(tag: string)

-- Get the applied class instance for a tagged instance
TagService:GetApplied(tag: string, instance: Instance) -> any

-- Get all applied instances for a tag
TagService:GetAllApplied(tag: string) -> {[Instance]: any}
```

### Tagger Module Pattern

```lua
local TagService = require(ReplicatedStorage.Services.TagService)
local MyClass = require(ReplicatedStorage.Classes.MyClass)

return function()
    TagService:Listen("MyTag", function(instance)
        -- Apply: instantiate the class
        return MyClass.new(instance)
    end, function(instance, classInstance)
        -- Unapply: cleanup
        classInstance:Destroy()
    end, workspace) -- Only listen in workspace
end
```

### Tag System Flow

1. Designer adds "MyTag" to a Part in Roblox Studio
2. Game starts → Init script runs → Tagger module runs
3. TagService detects "MyTag" on the Part
4. `apply` function is called → `MyClass.new(part)` is executed
5. Class instance is stored in TagService internal registry
6. If tag is removed or part is destroyed:
   - `unapply` function is called → `classInstance:Destroy()` is executed
   - Class instance is removed from registry

### Important Tagger Notes
- Tags are **case-sensitive**
- The `apply` function return value is stored and passed to `unapply` as the `data` parameter
- Ancestor parameter filters which instances trigger the listener (e.g., `workspace`, `PlayerGui`)
- Tag listeners automatically handle:
  - Tags added after initialization
  - Instances destroyed
  - Tags removed from existing instances

---

## XenterFace UI Framework

XenterFace is a tag-based UI framework located in `ReplicatedStorage/Frameworks/xenterface/`.

### Brief Overview
- **Purpose**: Manages UI page navigation, tabs, and animations via tags
- **Core Concept**: CollectionService tags on GUI elements trigger automatic behavior
- **Components**:
  - `Tab`: Clickable UI buttons that switch pages
  - `Page`: UI containers that show/hide based on active page
  - `Hover`: Hover effect handlers
  - `Controller`: Manages page groups and fires page change events
  - `Toggle`: Base class for activate/deactivate animations
  - `Sequence`: Animation sequence player

### XenterFace Usage Notes
- **Manual Handling**: The user will manually add tags and attributes to UI elements in Studio
- **Manual Menu Control**: Opening/closing of menus is handled manually via tags/attributes
- **UI Scripting**: Complex UI interactions (e.g., dynamic content, data binding, custom animations) require custom scripting beyond XenterFace

### XenterFace API (for scripting)
```lua
local xenterface = require(ReplicatedStorage.Frameworks.xenterface)

-- Get a controller for a PageGroup
local controller = xenterface:Controller("MainMenu")

-- Listen for page changes
controller.Fired:Connect(function(data)
    print(data.ActiveId)        -- Current page ID
    print(data.InactiveId)      -- Previous page ID
    print(data.ActivePage)      -- Active page GuiObject
    print(data.SelectedTab)     -- Tab that was clicked
end)

-- Manually fire a page change
controller:Fire("Settings") -- Switch to "Settings" page

-- Get a UI element by ID
local element = xenterface:Get("HealthBar") -- Uses ElementId attribute
```

**Key Attributes** (set in Studio):
- `PageGroup`: Groups tabs/pages together (e.g., "MainMenu")
- `PageId`: Identifies which page a tab/page belongs to
- `Preset`: Predefined animation preset name
- `Active`/`Inactive`: Custom animation sequence strings
- `ElementId`: Unique identifier for retrieving elements via code

---

## Code Syntax and Conventions

### General Guidelines
- **Type Annotations**: Always use type annotations for function parameters and returns
  ```lua
  function Service:Method(player: Player, amount: number): boolean
  ```

- **Naming Conventions**:
  - **PascalCase**: Services, Classes, module names
  - **camelCase**: Variables, function names, parameters
  - **UPPER_CASE**: Constants

- **Folder Organization**:
  - **Client-only** code → `ReplicatedStorage/`
  - **Server-only** code → `ServerStorage/`
  - **Shared** classes/configs → `ReplicatedStorage/` (server can access)

- **Error Handling**:
  - Use `pcall()` for Roblox API calls that may fail
  - Use `warn()` for non-fatal issues
  - Use `error()` for fatal issues that prevent proper function

### Service vs Class Decision Tree
```
Does it represent a single object/entity?
├─ YES → Use a Class
│   └─ Will it be instantiated via tags?
│       ├─ YES → Add to Tagger module
│       └─ NO → Manually instantiate where needed
│
└─ NO → Use a Service
    └─ Is it utility functions or game-wide management?
        └─ YES → Create as Service
```

### When to Use Tagger
Use the Tagger system when:
- You want designers to place objects in the world and have them "just work"
- The class represents something tied to a specific instance in the game world
- You need automatic cleanup when instances are destroyed

Don't use Tagger when:
- The class is created programmatically (e.g., bullet projectiles)
- You need precise control over instantiation timing
- The class doesn't correspond to a physical instance in the game

---

## Important Notes

### Service Loading Order
- All services in a folder are loaded in **arbitrary order**
- Don't rely on service X being loaded before service Y
- If Service A depends on Service B, require it inside the function that needs it:
  ```lua
  function ServiceA:DoThing()
      local ServiceB = require(ServerStorage.Services.ServiceB)
      ServiceB:Method()
  end
  ```

### Tag System Gotchas
- Tags added **before** the game starts are processed in `Tagger.luau`
- Tags added **after** game start are handled automatically by TagService
- If an instance is destroyed, its tag listeners are **automatically** cleaned up
- The `apply` function's return value is stored and passed to `unapply` later

### Data Persistence
- Uses **ProfileService** (external library)
- Wrapped by **DataSaveService** for convenience
- Profile template is in `ServerStorage/Services/DataSaveService.luau`
- Profiles are automatically loaded on player join and released on leave

### Communication Pattern
- Place RemoteEvents/RemoteFunctions in `ReplicatedStorage/Communication/`
- Organize by feature/system (e.g., `Communication/Shop/`, `Communication/Combat/`)
- Keep remotes grouped logically

### XenterFace Integration
- XenterFace handles basic page navigation automatically via tags
- For custom UI behavior (animations, data updates, etc.), write scripts that:
  - Listen to Controller events
  - Use `xenterface:Get(elementId)` to retrieve UI elements
  - Manually update UI properties as needed

---

## Quick Reference

### Creating a New Service
1. Create `ServiceName.luau` in appropriate Services folder
2. Use singleton pattern (no `.new()`)
3. It will auto-load on next game start

### Creating a New Class
1. Create `ClassName.luau` in appropriate Classes folder
2. Use metatable pattern with `.new()` constructor
3. Implement `:Destroy()` or `:Disconnect()` cleanup method
4. If tag-based, add to appropriate `Tagger.luau` module

### Adding a Tag Listener
Edit the appropriate `Modules/Tagger.luau`:
```lua
local MyClass = require(Classes.MyClass)

TagService:Listen("MyTag", function(instance)
    return MyClass.new(instance)
end, function(instance, obj)
    obj:Destroy()
end, workspace)
```

### Creating a Config
1. Create `ConfigName.luau` in appropriate Configs folder
2. Return a table with your configuration data
3. Require it in the service that needs it

---

## Example Workflow: Adding a "Collectible Coin" Feature

1. **Create the Class** (`ReplicatedStorage/Classes/Coin.luau`):
   ```lua
   local Coin = {}
   Coin.__index = Coin

   function Coin.new(part: BasePart)
       local self = setmetatable({}, Coin)
       self.Part = part
       self.Connections = {}

       table.insert(self.Connections, part.Touched:Connect(function(hit)
           self:OnTouched(hit)
       end))

       return self
   end

   function Coin:OnTouched(hit)
       local player = game.Players:GetPlayerFromCharacter(hit.Parent)
       if player then
           -- Award coin logic here
           self.Part:Destroy()
       end
   end

   function Coin:Destroy()
       for _, conn in self.Connections do
           conn:Disconnect()
       end
       self.Part:Destroy()
   end

   return Coin
   ```

2. **Add Tag Listener** (in `ReplicatedStorage/Modules/Tagger.luau`):
   ```lua
   local Coin = require(ReplicatedStorage.Classes.Coin)

   TagService:Listen("Coin", function(instance)
       return Coin.new(instance)
   end, function(instance, coin)
       coin:Destroy()
   end, workspace)
   ```

3. **In Roblox Studio**: Add "Coin" tag to any Part
4. **Test**: Coin automatically becomes interactive when game starts

---

## VortexFX - 3D Particle System

VortexFX is a powerful open-source 3D particle system located in `ServerStorage/Classes/VortexFX/`. Unlike Roblox's built-in ParticleEmitter which uses 2D billboards, VortexFX emits actual 3D parts or models as particles with advanced behaviors.

### Core Concept

VortexFX creates particles by cloning physical instances (BaseParts or Models) and simulating them with custom physics, behaviors, and visual effects. It's ideal for:
- Advanced visual effects (explosions, magic spells, environmental effects)
- Custom particle behaviors not possible with ParticleEmitters
- Audio-reactive visuals
- Complex particle grouping and formations

### Basic Usage

```lua
local VortexFX = require(game.ServerStorage.Classes.VortexFX)

-- Create an emitter attached to a part or attachment
local emitter = VortexFX.new(workspace.EmissionPoint)

-- Configure the emitter
emitter:Create({
    -- Basic Properties
    Enabled = true,
    Rate = 20,                                  -- Particles per second
    Lifetime = NumberRange.new(2, 5),           -- How long particles live
    Speed = NumberRange.new(10, 20),            -- Initial speed

    -- Visual Properties
    Color = Color3.fromRGB(255, 100, 50),       -- Or ColorSequence
    Size = NumberSequence.new(2),               -- Or Vector3 or number
    Transparency = NumberSequence.new(0),       -- Fade over lifetime

    -- Physics
    Acceleration = Vector3.new(0, -10, 0),      -- Gravity-like force
    Drag = 0.1,                                 -- Velocity dampening

    -- Emission
    EmissionDirection = Enum.NormalId.Top,      -- Direction to emit
    SpreadAngle = Vector3.new(45, 45, 0),       -- Spread in degrees
    EmissionShape = Enum.ParticleEmitterShape.Box, -- Box, Sphere, Cylinder
})

-- Start emitting
emitter:Start()

-- Stop emitting (existing particles continue until lifetime ends)
emitter:Stop()

-- Stop and clean up everything
emitter:Kill()
```

### Reference Objects

Instead of basic parts, you can clone any BasePart or Model as particles:

```lua
local VortexFX = require(game.ServerStorage.Classes.VortexFX)
local emitter = VortexFX.new(workspace.EmissionPoint)

emitter:Create({
    ReferenceObject = game.ReplicatedStorage.ParticleModels.Sparkle, -- Model or MeshPart
    KeepOriginalColors = true,          -- Preserve model's colors
    KeepOriginalMaterials = true,       -- Preserve model's materials
    KeepOriginalTransparencies = false, -- Allow transparency animation

    Rate = 10,
    Lifetime = NumberRange.new(3, 5),
    Speed = NumberRange.new(5),
})

emitter:Start()
```

### Particle Grouping

Particles can be organized into groups where "follower" particles follow a "heart" particle:

```lua
emitter:Create({
    Grouped = true,
    GroupAmount = 5,                    -- Number of groups to create
    ParticlesPerGroup = 10,             -- Particles per group

    -- Group Behaviors:
    GroupBehavior = "Follow",           -- Options: Follow, Cluster, Walk, Avoid, OneToOne, Orbit
    GroupRotationBehavior = "Clone",    -- Followers copy heart rotation

    -- What happens when heart dies:
    GroupBehaviorOnHeartDeath = "Scatter", -- Options: Scatter, Continue, Reassign, Kill
    ScatterPower = 10,                  -- Strength of scatter effect

    -- Orbit-specific (if GroupBehavior = "Orbit")
    GroupOrbitRange = 10,
    GroupOrbitSpeed = 1,
    GroupOrbitAxis = Vector3.new(0, 1, 0),
})
```

### Physics Features

```lua
emitter:Create({
    -- Collision Detection
    EnableCollision = true,
    ParticlesAreSolid = false,          -- false = slide on collision, true = bounce
    CollisionRange = nil,               -- Auto-calculated from particle size
    OnCollision = function(particlePart, magnitude)
        -- Called when particle collides
    end,

    -- Attractors/Repulsors
    Attractor = workspace.AttractorPart, -- Or {part1, part2, ...}
    AttractorRange = 40,
    AttractorIntensity = 10,
    AttractorStyle = Enum.EasingStyle.Linear,

    Repulsor = workspace.RepulsorPart,
    RepulsorRange = 40,
    RepulsorIntensity = 10,

    -- Velocity Inheritance
    VelocityInheritance = 0.5,          -- Inherit emitter's velocity (0-1)
    VelocityInheritor = workspace.MovingPart, -- Part to inherit from

    -- Face Direction
    FaceVelocity = true,                -- Particles face their movement direction
    FaceVelocitySmoothness = 0.5,
    LookAt = workspace.LookTarget,      -- Or CFrame, Vector3, Attachment
})
```

### Audio Reactivity

Particles can react to sound playback:

```lua
local sound = workspace.Music

emitter:Create({
    AudioReactive = sound,

    -- What reacts to audio:
    AudioInfluencedColor = true,        -- Hue shifts with loudness
    AudioInfluencedSpeed = true,        -- Speed changes with loudness
    AudioInfluencedSize = true,         -- Size changes with loudness

    -- Multipliers:
    AudioMultiplierSpeed = 2,           -- 2x speed at max loudness
    AudioMultiplierSize = 1.5,          -- 1.5x size at max loudness
    AudioHueShift = 0.15,               -- Hue shift amount

    -- Beat Detection:
    BeatDetectionThreshold = 22.5,      -- Loudness change for beat
    OnBeat = function(particlePart)
        -- Called on beat detection
    end,
})
```

### Trajectorial Movement

Particles can follow a path through vertices:

```lua
emitter:Create({
    TrajectorialVertices = {
        workspace.Point1,
        workspace.Point2,
        workspace.Point3,
    },
    TrajectorialSmoothening = 0.1,      -- How smoothly to turn (0-1)
})
```

### Instability (Jitter)

Add random jitter/shake to particles:

```lua
emitter:Create({
    Instability = 5,                    -- Or NumberRange for randomness
    InstabilityIntensity = 10,          -- How often jitter changes
    InstabilitySmoothness = 0.5,        -- Smoothness of jitter (0-1)
})
```

### Performance Optimization

VortexFX includes multiple performance features for client-side scripts:

```lua
emitter:Create({
    -- Frame Rate
    FrameRate = 60,                     -- Update rate (default 60)
    AdaptiveFrameRate = true,           -- Lower FPS when far/many particles

    -- Particle Limits
    MaximumParticleCount = 240,
    MinimumParticleCount = 5,
    AdaptiveParticleLimits = true,      -- Adjust based on distance

    -- Culling (CLIENT ONLY)
    CullingEnabled = true,              -- Stop emitting when off-screen
    SingularParticleCulling = true,     -- Destroy particles when off-screen
    AggressiveCullingEnabled = true,    -- More aggressive culling
    RenderDistance = 514,               -- Max distance to render
    FocusAware = true,                  -- Pause when window unfocused
})
```

**Important**: Culling features only work in client-side LocalScripts. The module will warn if used on server.

### Callback Functions

```lua
emitter:Create({
    OnSpawn = function(particlePart)
        -- Called when particle is created
    end,

    HalfLife = function(particlePart)
        -- Called when particle reaches 50% lifetime
    end,

    OnDeath = function(particlePart)
        -- Called when particle is destroyed
    end,

    ConstantFunction = function(particlePart)
        -- Called every frame for each particle (use sparingly!)
    end,
})
```

### Emitter Control Methods

```lua
-- Start/Stop
emitter:Start()                         -- Begin emitting
emitter:Stop()                          -- Stop emitting (particles continue)
emitter:Kill()                          -- Stop and destroy all particles

-- Manual Emission
emitter:EmitParticle(10)                -- Emit 10 particles immediately

-- Particle Inspection
local count = emitter:GetActiveParticlesCount()

-- Individual Particle Control
emitter:FreezeParticle(particlePart)
emitter:UnfreezeParticle(particlePart)
emitter:DestroyParticle(particlePart)
emitter:SetParticlePosition(particlePart, Vector3.new(0, 10, 0))
emitter:SetParticleOrientation(particlePart, Vector3.new(0, 90, 0))
emitter:ChangeParticleProperty(particlePart, "velocity", Vector3.new(10, 0, 0))
```

### Emitter ID System

Give emitters unique IDs to retrieve them later:

```lua
emitter:Create({
    EmitterID = "ExplosionEffect",
})

-- Later, anywhere in code:
local foundEmitter = VortexFX:GetEmitterFromID("ExplosionEffect")
```

### Important Notes

1. **Object Caching**: VortexFX uses an internal ObjectCache for performance. Parts are pooled and reused when not using ReferenceObject.

2. **Client vs Server**:
   - VortexFX can run on both client and server
   - Performance features (culling, render distance) only work on client
   - For best performance, run visual effects on client

3. **ReferenceObject Requirements**:
   - Models must have PrimaryPart set
   - Objects must have Archivable = true
   - Scripts in cloned objects are automatically destroyed

4. **Deprecated Properties**: The following are deprecated (use ReferenceObject instead):
   - IsShapeMesh, MeshID, TextureID
   - ParticleEmitter2D, Trail
   - EmitLight (apply lights to ReferenceObject)

5. **Collision Groups**: Set `CollisionGroup` property to assign particles to collision groups

6. **WindAffectsDrag**: If true, particles are affected by workspace.GlobalWind

### Common Use Cases

**Simple Explosion Effect:**
```lua
local emitter = VortexFX.new(explosionPoint)
emitter:Create({
    Rate = 100,
    Lifetime = NumberRange.new(0.5, 1),
    Speed = NumberRange.new(20, 40),
    Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 2),
        NumberSequenceKeypoint.new(1, 0),
    }),
    Color = ColorSequence.new(Color3.fromRGB(255, 100, 0)),
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(1, 1),
    }),
    Drag = 0.5,
})
emitter:Start()
task.wait(0.1)
emitter:Stop()
```

**Magic Orb Following Player:**
```lua
local emitter = VortexFX.new(character.HumanoidRootPart)
emitter:Create({
    Rate = 30,
    Lifetime = NumberRange.new(1, 2),
    Speed = NumberRange.new(2, 5),
    Color = Color3.fromRGB(100, 200, 255),
    Size = NumberSequence.new(0.5),
    Attractor = character.HumanoidRootPart,
    AttractorRange = 10,
    AttractorIntensity = 5,
    EmissionShape = Enum.ParticleEmitterShape.Sphere,
})
emitter:Start()
```

**Audio-Reactive Visualizer:**
```lua
local emitter = VortexFX.new(workspace.SpeakerAttachment)
emitter:Create({
    AudioReactive = workspace.Music,
    AudioInfluencedColor = true,
    AudioInfluencedSize = true,
    AudioMultiplierSize = 3,
    Rate = 50,
    Lifetime = NumberRange.new(2, 3),
    Speed = NumberRange.new(5),
    Color = Color3.fromRGB(255, 0, 255),
})
emitter:Start()
```

---

*This README is designed for LLM consumption to understand the codebase architecture without re-analyzing files each session.*
