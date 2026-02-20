# Abandoned Building Game - Implementation Tasks

Tasks are ordered logically: foundation systems → independent systems → integration systems.

## IMPORTANT: Multi-Place Architecture

This game uses **two separate Roblox places** (classic Roblox style):

**Place 1 - Lobby:**
- Players spawn here on game join
- Map selection, party management, progression display
- Tasks 1, 2, 5, 9 primarily exist here
- Uses DataStores for cross-place persistence

**Place 2 - Mission:**
- Players teleported here when mission starts
- All gameplay (map generation, enemies, artifacts, quota, extraction)
- Tasks 3, 4, 6, 7, 8, 10, 11, 12 primarily exist here
- Separate servers for each mission instance
- Players teleported back to Lobby on mission end

**Data Persistence:**
- ProfileService/DataStores work across both places automatically
- Mission parameters passed via TeleportService TeleportData

---

# Task 1: DataSaveService Setup - Difficulty: 2/5

## Overview
Extend existing DataSaveService to persist player currency, unlocked maps, and mission statistics across sessions.

## Functionality Requirements

### Profile Template Extension
- Add `Currency` field (number) - Total money earned across missions
- Add `UnlockedMaps` field (array of map IDs) - Which maps player has unlocked (Map 1 unlocked by default)
- Add `MissionStats` field (dictionary) - Track downs, artifacts collected, best ratings per map

### Currency Management
- Currency starts at $0 for new players
- Currency can only increase (never decrease or go negative)
- Award currency only on successful mission completion (quota met + extraction)
- Each player receives full mission total individually

### Map Unlock Tracking
- Map 1 unlocked by default for all players
- Maps 2-8 unlock sequentially when previous map is completed successfully
- Unlock status persists permanently once achieved
- Completed on any difficulty counts for unlock

## Edge Cases to Handle
- Profile fails to load → Retry with exponential backoff, kick if fails after 3 attempts
- Player rejoins mid-mission → Load existing profile, current mission progress is session-based only
- Mission completes but player disconnects before save → Currency awarded before mission end, should persist
- Invalid data in profile → Reset corrupted fields to defaults, warn player

## Suggested Technical Outline

**Services:**
- Extend `DataSaveService` (Server) - Add `:AwardCurrency(player, amount)`, `:UnlockMap(player, mapId)`, `:GetUnlockedMaps(player)`, `:RecordMissionStats(player, mapId, stats)`

**Communication:**
- RemoteEvent: `CurrencyUpdated` (Server → Client: sync currency display)
- RemoteEvent: `MapUnlocked` (Server → Client: show unlock notification)

**Configs:**
- Update profile template in existing DataSaveService with new fields

## Testing Checklist
- [ ] New profile creates with Map 1 unlocked and $0 currency
- [ ] Currency persists after server rejoin
- [ ] Map unlocks persist after server rejoin
- [ ] Cannot unlock Map 3 without completing Map 2
- [ ] Currency awarded only on successful extraction
- [ ] Profile gracefully handles corrupted data
- [ ] Multiple players can save concurrently without conflicts

## Notes
- Use existing DataSaveService infrastructure - just extend the profile template
- All currency/unlock operations must be server-authoritative
- Fire client events after successful save for UI updates
- Consider caching unlocked maps server-side for quick access during lobby

---

# Task 2: Difficulty System - Difficulty: 1/5

## Overview
Config-driven system that scales quota requirements, artifact values, enemy behavior, and environmental factors across three difficulty modes.

## Functionality Requirements

### Three Difficulty Modes
- Normal: Standard experience, baseline values
- Hard: Increased challenge and rewards
- Nightmare: Maximum difficulty

### Difficulty Multipliers (Config-Driven)
- Quota multiplier (affects required mission quota)
- Artifact value multiplier (affects money earned per artifact)
- Enemy speed multiplier
- Enemy detection range multiplier
- Lighting/brightness modifier

### Selection & Application
- Difficulty selected in lobby before mission starts
- Applied when mission loads
- Affects all relevant systems (quotas, enemies, artifacts)

## Edge Cases to Handle
- Invalid difficulty selected → Default to Normal
- Difficulty changed mid-mission → Not allowed, must return to lobby

## Suggested Technical Outline

**Services:**
- `DifficultyService` (Server) - Key methods: `:SetDifficulty(difficulty)`, `:GetCurrentDifficulty()`, `:GetMultiplier(stat)`

**Configs:**
- `DifficultyConfig.luau` (ServerStorage/Configs) - Dictionary with Normal/Hard/Nightmare keys, each containing multiplier values

## Testing Checklist
- [ ] Difficulty correctly applied when mission starts
- [ ] All systems respect difficulty multipliers
- [ ] Config changes apply without code changes
- [ ] Invalid difficulty defaults to Normal

## Notes
- This is pure configuration - other systems will query this for multipliers
- Keep all values in config for easy balancing
- Future: Add difficulty-specific mechanics beyond just multipliers

---

# Task 3: Artifact System - Difficulty: 3/5

## Overview
Players collect artifacts scattered throughout maps, carry up to 3 at a time, and deposit them at the truck for monetary value.

## Functionality Requirements

### Artifact Structure
- Each artifact has: unique ID, type name, monetary value, rarity tier
- Artifact index/catalog tracks all discovered artifact types
- Different artifact types distributed across maps

### Collection Mechanics
- Player approaches artifact → Prompt appears to collect
- Player can carry up to 3 artifacts simultaneously
- No weight system, no movement penalties
- Collecting when inventory full → Prompt to drop an artifact first

### Drop & Swap
- Players can drop artifacts anywhere in the map
- Dropped artifacts remain where placed (persist in world)
- Can swap artifacts: drop one, pick up another
- Dropped artifacts visible to all players

### Deposit at Truck
- Truck has deposit zone (proximity trigger)
- Player enters zone → Prompt to deposit all carried artifacts
- Depositing adds artifact values to team quota total
- Server validates artifact values before adding to quota

### Artifact Index/Catalog
- Track which artifact types each player has discovered
- First-time discovery of new artifact type → Record in profile
- Client UI can display collection progress

## Edge Cases to Handle
- Player downed while carrying artifacts → Drop all artifacts at down location
- Player disconnects with artifacts → Artifacts dropped at last position
- Multiple players try to collect same artifact → First player to trigger gets it, artifact destroyed
- Artifact dropped in unreachable location → Allow (player mistake)
- Invalid artifact data → Reject deposit, warn server console

## Suggested Technical Outline

**Services:**
- `ArtifactService` (Server) - Key methods: `:SpawnArtifact(position, artifactId)`, `:ValidateDeposit(player, artifacts)`
- `ArtifactService` (Client) - Key methods: `:RequestCollect(artifactInstance)`, `:RequestDrop(slotIndex)`, `:RequestDeposit()`

**Classes:**
- `Artifact` (ServerStorage/Classes) - Represents artifact instance in world, handles collection

**Communication:**
- RemoteEvent: `CollectArtifact` (Client → Server: request collection)
- RemoteEvent: `DropArtifact` (Client → Server: request drop)
- RemoteEvent: `DepositArtifacts` (Client → Server: deposit request)
- RemoteEvent: `InventoryUpdated` (Server → Client: sync carried artifacts)

**Tags:**
- "Artifact" → `Artifact` class (placed in workspace during map generation)

**UI/Client Scripting:**
- Proximity prompt on artifacts for collection
- Inventory UI shows 3 slots with artifact icons
- Drop button for each inventory slot
- Deposit prompt when near truck

**Configs:**
- `ArtifactConfig.luau` (ReplicatedStorage/Configs) - Array of artifact types with: id, name, baseValue, rarity, icon

## Testing Checklist
- [ ] Can collect artifacts when inventory not full
- [ ] Cannot collect when inventory full (shows message)
- [ ] Can drop artifacts and they remain in world
- [ ] Depositing correctly adds value to quota
- [ ] Artifacts dropped when player downed
- [ ] Artifact index tracks discoveries
- [ ] Multiple players cannot collect same artifact
- [ ] Server validates all artifact operations

## Notes
- Artifact values affected by difficulty multiplier (query DifficultyService)
- Use Tags for artifact instances - designers can place custom locations
- Consider visual indicator for artifact rarity (glow color, particle effects)
- Integration: QuotaSystem will listen for deposits to update team total

---

# Task 4: Quota & Deposit System - Difficulty: 3/5

## Overview
Track team's collective mission quota progress. Quota must be met before extraction is allowed. Team shares quota goal but each player gets full rewards.

## Functionality Requirements

### Quota Tracking
- Each mission has required monetary quota (varies by map and difficulty)
- Team shares single quota value (all players contribute to same total)
- Quota starts at $0 at mission start
- Deposited artifacts add their value to quota total
- Current quota progress visible to all players

### Quota Calculation
- Base quota defined per map in config
- Multiplied by difficulty modifier (from DifficultyService)
- Displayed to players in lobby before mission starts

### Deposit Zone (Truck)
- Truck has proximity trigger zone
- Players enter zone → Can deposit carried artifacts
- Server validates and processes deposits
- Updates team quota total
- Broadcasts updated total to all clients

### Extraction Eligibility
- Extraction only available once quota is met
- "Finish Mission" button enabled when quota >= required
- Exceeding quota is allowed (bonus money)

### Mission Completion Rewards
- If mission successful: Each player receives full mission total individually
- Example: Quota = $400, team collects $500 → each player gets $500
- If mission fails: No money awarded to anyone

## Edge Cases to Handle
- Player deposits while quota calculation in progress → Queue deposits, process sequentially
- All players disconnect before extraction → Mission fails, no rewards
- Player deposits invalid artifacts → Reject deposit, log warning
- Quota met mid-deposit → Enable extraction immediately
- Network lag causes double-deposit → Server-side validation prevents duplicates

## Suggested Technical Outline

**Services:**
- `QuotaService` (Server) - Key methods: `:GetRequiredQuota()`, `:GetCurrentTotal()`, `:AddToQuota(amount)`, `:IsQuotaMet()`, `:AwardMissionRewards()`

**Communication:**
- RemoteEvent: `QuotaUpdated` (Server → Client: broadcast new quota total)
- RemoteEvent: `QuotaMet` (Server → Client: enable extraction button)

**UI/Client Scripting:**
- Quota display shows: "$XXX / $YYY" with progress bar
- Updates in real-time when team deposits artifacts
- Visual/audio feedback when quota met
- Extraction button grayed out until quota met

**Configs:**
- `QuotaConfig.luau` (ServerStorage/Configs) - Base quota values per map

## Testing Checklist
- [ ] Quota correctly calculated with map + difficulty modifiers
- [ ] Team quota updates when any player deposits
- [ ] All clients see same quota value (synced)
- [ ] Extraction disabled until quota met
- [ ] Exceeding quota works correctly (bonus money)
- [ ] Rewards awarded correctly on successful extraction
- [ ] No rewards on failed mission
- [ ] Server validates all deposits before updating quota

## Notes
- Integrate with ArtifactService to receive deposit events
- Integrate with DifficultyService to get quota multiplier
- Integrate with DataSaveService to award currency on success
- Consider visual celebration when quota first met (particle effect, sound)

---

# Task 5: Map Unlock & Progression System - Difficulty: 2/5

## Overview
Manage sequential unlocking of 8 maps. Players must complete previous map successfully to unlock next map. Track completion status and best ratings per map.

## Functionality Requirements

### Sequential Unlock System
- 8 maps total (Map 1 → Map 2 → ... → Map 8)
- Map 1 unlocked by default for all players
- Maps 2-8 locked initially
- Unlock by completing previous map successfully (quota met + extraction)
- Can complete on any difficulty for unlock credit
- Once unlocked, remains unlocked permanently

### Unlock Validation
- When mission ends successfully, check if next map should unlock
- Example: Complete Map 3 → Unlock Map 4
- Award unlock to all players who extracted successfully
- Store unlock status in player profile (DataSaveService)

### Map Selection
- Lobby displays all 8 maps with lock/unlock status
- Locked maps show lock icon, cannot be selected
- Unlocked maps can be played any time, any difficulty

### Completion Tracking
- Track which maps each player has completed
- Track best rating achieved per map per difficulty (for leaderboard/stats)

## Edge Cases to Handle
- Player completes map but already has next unlocked → No error, just skip
- Player joins mission for locked map → Kick with message "Map not unlocked"
- Map 8 completion → No next map to unlock, just congratulations
- Some players extract, others fail → Only successful extractors get unlock

## Suggested Technical Outline

**Services:**
- `MapProgressionService` (Server) - Key methods: `:UnlockNextMap(player)`, `:IsMapUnlocked(player, mapId)`, `:RecordCompletion(player, mapId, difficulty, rating)`

**Communication:**
- RemoteFunction: `IsMapUnlocked` (Client → Server: check if player can select map)
- RemoteEvent: `MapUnlocked` (Server → Client: show unlock notification UI)

**UI/Client Scripting:**
- Map selection UI shows 8 maps with lock indicators
- Locked maps are grayed out/unclickable
- Show unlock animation when new map unlocked
- Display completion status and best rating per map

**Configs:**
- `MapConfig.luau` (ServerStorage/Configs) - Map IDs, names, unlock requirements

## Testing Checklist
- [ ] Map 1 unlocked by default for new players
- [ ] Completing Map X unlocks Map X+1
- [ ] Unlock persists across sessions
- [ ] Cannot select locked maps in lobby
- [ ] Completing on any difficulty unlocks next map
- [ ] Only successful extractors get unlock
- [ ] Map 8 completion handled gracefully (no crash)

## Notes
- Integrate with DataSaveService for persistence
- Integrate with ExtractionSystem to detect successful completions
- Future: Add map themes, descriptions, enemy previews in UI

---

# Task 6: Enemy AI System - Difficulty: 5/5

## Overview
Implement multiple enemy types with different AI behaviors. Enemies detect, chase, and attack players. Each enemy type requires unique behavior logic.

## Functionality Requirements

### Enemy Behavior Types (Examples from Design Doc)
- **Chase Behavior**: Actively pursues when detected, requires breaking line of sight
- **Weeping Angel Behavior**: Only moves when not being observed by any player
- **Blind/Sound-Based**: Cannot see but tracks player movement sounds

### Detection Systems
- Sight-based detection: Ray-cast line of sight, detection range, FOV cone
- Sound-based detection: Proximity to loud actions (running, dropping items)
- Proximity detection: Enter radius triggers awareness

### Attack System
- Enemy reaches attack range → Trigger attack
- Attack hits player → Player enters down state (see Task 7)
- Attack animations and timing

### Difficulty Scaling
- Query DifficultyService for multipliers
- Apply speed, detection range, aggression modifiers based on difficulty

### Enemy Spawning
- Enemies spawn when map loads (placed by MapGeneration system)
- Each map has specific enemy roster defined in config
- Spawn locations determined by map generation

## Edge Cases to Handle
- All players downed → Mission fails (handled by DownStateSystem)
- Enemy targets disconnected player → Switch to nearest player
- Enemy stuck in geometry → Unstuck logic or despawn/respawn
- Player leaves detection range → Enemy patrol behavior or idle
- Multiple enemies target same player → Allow (creates challenge)

## Suggested Technical Outline

**Services:**
- `EnemyService` (Server) - Key methods: `:SpawnEnemy(enemyType, position)`, `:GetNearestPlayer(position)`

**Classes:**
- `BaseEnemy` (ServerStorage/Classes) - Base class with shared logic (health, movement, attack)
- `ChaseEnemy` (ServerStorage/Classes) - Inherits BaseEnemy, implements chase behavior
- `WeepingAngelEnemy` (ServerStorage/Classes) - Inherits BaseEnemy, observer-based movement
- `BlindEnemy` (ServerStorage/Classes) - Inherits BaseEnemy, sound-based tracking
- Additional enemy types as needed

**Communication:**
- RemoteEvent: `EnemyAttacked` (Server → Client: play attack animation/sound on client)

**Tags:**
- Enemies spawned programmatically (not tag-based)

**Configs:**
- `EnemyConfig.luau` (ServerStorage/Configs) - Enemy types with: id, speed, detectionRange, attackDamage, behavior type

## Testing Checklist
- [ ] Each enemy type behaves uniquely as designed
- [ ] Detection systems work correctly (sight, sound, proximity)
- [ ] Enemies successfully attack and down players
- [ ] Difficulty modifiers correctly applied to enemy stats
- [ ] Enemies handle player disconnects gracefully
- [ ] Multiple enemies can operate simultaneously without conflicts
- [ ] Pathfinding works on procedurally generated maps
- [ ] Performance acceptable with multiple enemies active

## Notes
- Difficulty 5/5 due to complex AI, multiple behavior types, pathfinding on proc-gen maps
- Use Roblox PathfindingService for navigation
- Consider using AI state machines for behavior logic
- Integrate with DifficultyService for stat multipliers
- Integrate with DownStateSystem for attack results
- Each enemy behavior may need unique detection/tracking logic

---

# Task 7: Down State & Revival System - Difficulty: 3/5

## Overview
When enemy attacks player, player enters "down state" where they can crawl but are incapacitated. Teammates can revive downed players. If all players downed, mission fails.

## Functionality Requirements

### Down State Mechanics
- Player hit by enemy → Enter down state immediately
- Downed player can crawl slowly (reduced movement speed)
- Downed player cannot collect artifacts, attack, or interact with most objects
- Artifacts carried by downed player drop at down location
- Downed player can still communicate (voice/text)

### Revival System
- Teammate approaches downed player → Prompt to revive
- Revival requires holding interaction for duration (config-driven, e.g., 3 seconds)
- Reviving player is vulnerable (cannot move or defend)
- Successful revival → Downed player returns to normal state
- Revival interrupted (reviver moves away or attacked) → Restart revival

### Total Party Wipe
- If all players are downed simultaneously → Mission fails immediately
- Server checks player states after each down event
- Trigger mission failure flow

### Visual & Audio Feedback
- Downed player screen effects (desaturation, vignette)
- Revival progress bar UI for both players
- Audio cues for down state and revival

## Edge Cases to Handle
- Player downed while being revived → First player dies, second enters down state
- Reviver disconnects mid-revival → Revival cancelled
- Last standing player downed → Mission fails
- Player downed near mission-critical location → Can still be revived
- Rapid sequential downs → Check for total wipe after each down

## Suggested Technical Outline

**Services:**
- `DownStateService` (Server) - Key methods: `:DownPlayer(player)`, `:StartRevival(reviver, downed)`, `:CancelRevival(reviver)`, `:CheckTotalWipe()`
- `DownStateService` (Client) - Key methods: `:ShowDownedEffects()`, `:ShowRevivalProgress(progress)`

**Classes:**
- None (state management handled by service)

**Communication:**
- RemoteEvent: `PlayerDowned` (Server → Client: trigger downed effects)
- RemoteEvent: `RevivalStarted` (Server → Client: show revival UI)
- RemoteEvent: `RevivalProgress` (Server → Client: update progress bar)
- RemoteEvent: `RevivalCompleted` (Server → Client: remove effects)
- RemoteEvent: `RevivalCancelled` (Server → Client: hide UI)

**UI/Client Scripting:**
- Downed player sees screen effects, crawl-only mode
- Revive prompt appears when near downed player
- Revival progress bar for both players
- Audio/visual feedback on successful revival

**Configs:**
- `DownStateConfig.luau` (ServerStorage/Configs) - Revival duration, crawl speed, etc.

## Testing Checklist
- [ ] Player enters down state when attacked
- [ ] Downed player can crawl but not perform other actions
- [ ] Artifacts drop when player downed
- [ ] Revival works correctly with progress and interruption
- [ ] Total party wipe detected and triggers mission failure
- [ ] Downed effects apply and remove correctly
- [ ] Revival UI syncs between reviver and downed player
- [ ] Multiple simultaneous revivals work independently

## Notes
- Integrate with EnemyAI system (enemies trigger down state)
- Integrate with ArtifactSystem (drop artifacts on down)
- Integrate with MissionFlow system (trigger failure on total wipe)
- Consider adding down state timer (optional bleed-out mechanic)

---

# Task 8: Procedural Map Generation System - Difficulty: 5/5

## Overview
Generate procedurally-arranged maps from pre-designed room templates. Each map theme has unique room sets. Generation ensures connected, navigable layouts with entry point at truck.

## Functionality Requirements

### Room Template System
- Pre-designed room templates (small rooms, large rooms, hallways, staircases, key rooms)
- Each template has connection points (doorways/openings) for linking
- Templates organized by map theme
- Room templates designed in Studio, stored in ReplicatedStorage

### Generation Algorithm
- Start at entry point (truck location)
- Place rooms according to theme-specific rules
- Ensure all rooms are reachable from entry
- Balance room type distribution (small/large/hallway ratio)
- Place 1-3 key rooms per map based on size
- Maintain recognizable structure per theme

### Connection System
- Match connection points between rooms
- Rotate rooms to align doorways
- Ensure valid pathfinding between all rooms
- Avoid overlapping rooms or invalid placements

### Map Scaling
- Maps 1-3: Small (fewer rooms, simpler layouts)
- Maps 4-6: Medium (moderate room count)
- Maps 7-8: Large (most rooms, multi-floor)

### Artifact & Enemy Spawning
- After map generation, place spawn points
- Artifact spawn points based on room type/risk
- Enemy spawn points in strategic locations
- Spawn point density scales with map size

## Edge Cases to Handle
- Generation fails to connect all rooms → Retry with different seed
- Invalid room placement (overlaps, unreachable) → Backtrack and try alternate placement
- Seed produces unplayable map → Regenerate with new seed, log issue
- Performance concerns with large maps → Generate in chunks, use streaming if needed

## Suggested Technical Outline

**Services:**
- `MapGenerationService` (Server) - Key methods: `:GenerateMap(mapId, seed)`, `:PlaceRoom(template, position, rotation)`, `:ValidateConnections()`

**Classes:**
- `RoomTemplate` (ServerStorage/Classes) - Represents a room template with connection points
- `MapLayout` (ServerStorage/Classes) - Manages generated map structure

**Communication:**
- None (generation is server-only, happens before players enter)

**Configs:**
- `MapGenerationConfig.luau` (ServerStorage/Configs) - Per-map theme: room templates, distribution rules, size parameters

## Testing Checklist
- [ ] Generated maps are fully connected and navigable
- [ ] Room templates align correctly at connection points
- [ ] Map size scales correctly (small/medium/large)
- [ ] Each map theme uses appropriate room sets
- [ ] Artifact and enemy spawn points placed logically
- [ ] Generation completes in reasonable time (<5 seconds)
- [ ] Same seed produces same map (deterministic)
- [ ] No overlapping or floating rooms
- [ ] Performance acceptable for largest maps

## Notes
- Difficulty 5/5: Complex spatial algorithms, backtracking, validation, performance optimization
- Research: Graph-based generation, BSP trees, or Wave Function Collapse
- Consider using modular building system for room templates
- Test with various seeds to ensure consistent quality
- Integration: ArtifactService and EnemyService spawn after generation complete

---

# Task 9: Lobby System - Difficulty: 4/5

## Overview
3D explorable lobby (Place 1) where players select maps, choose difficulty, manage party, and view progression stats. Combines physical space with UI overlays.

## Functionality Requirements

### Place 1 - Lobby
**IMPORTANT:** This entire system exists in Place 1 (Lobby place). Players spawn here on game join and return here after missions.

### Map Selection Interface
- Display all 8 maps with lock/unlock status
- Show map name, theme, enemy types, difficulty options
- Select unlocked map to queue for mission
- Choose difficulty mode (Normal/Hard/Nightmare)
- Display required quota for selected map + difficulty

### Party Management
- Host can create public or private lobbies
- Host can kick players
- Players can join via lobby browser or invite
- Ready-up system: All players must ready before mission starts
- Player list shows ready status for each player

### Progression Display
- Show player's current total currency (load from DataSaveService)
- Show maps unlocked progress (X/8)
- Show stats: missions completed, best ratings, total artifacts collected
- Leaderboard UI (optional)

### Mission Launch
- Host starts mission once all players ready
- Prepare TeleportData with: selected map ID, difficulty, player list
- Use TeleportService to teleport all party members to Place 2 (Mission place)
- If teleport fails → Show error, keep players in lobby

### 3D Lobby Space
- Players can walk around lobby
- Physical UI panels (map selection terminal, stats board)
- Social space for player interaction while waiting

## Edge Cases to Handle
- Host disconnects → Migrate host to next player or disband lobby
- Player readies then disconnects → Remove from ready count
- All players ready, then one unreadies → Cannot start until all ready again
- Player tries to select locked map → Show lock message
- Invalid lobby state → Reset lobby to default state
- Mission start fails (teleport error) → Show error message, keep players in lobby
- Player rejoins lobby after mission → Clean up old party state

## Suggested Technical Outline

**Services:**
- `LobbyService` (Server - Place 1) - Key methods: `:CreateLobby(host)`, `:JoinLobby(player, lobbyId)`, `:ReadyPlayer(player)`, `:StartMission(lobbyId)`, `:KickPlayer(host, target)`, `:TeleportToMission(players, mapId, difficulty)`
- `LobbyService` (Client - Place 1) - Key methods: `:ShowMapSelection()`, `:UpdatePlayerList()`, `:Ready()`, `:Unready()`

**Communication:**
- RemoteEvent: `CreateLobby` (Client → Server)
- RemoteEvent: `JoinLobby` (Client → Server)
- RemoteEvent: `ReadyUp` (Client → Server)
- RemoteEvent: `StartMission` (Client → Server)
- RemoteEvent: `KickPlayer` (Client → Server)
- RemoteEvent: `LobbyUpdated` (Server → Client: sync lobby state)
- RemoteEvent: `MissionStarting` (Server → Client: begin transition, show loading screen)

**TeleportService Integration:**
- Use `TeleportService:TeleportAsync()` with TeleportOptions
- Pass data via TeleportData: `{ MapId = X, Difficulty = "Normal", Players = {...} }`
- Target Place ID configured in LobbyConfig

**UI/Client Scripting:**
- Map selection UI with scrollable list of maps
- Lock/unlock indicators with hover tooltips
- Difficulty selector (3 buttons: Normal/Hard/Nightmare)
- Player list with ready checkmarks
- Ready/Unready button
- Start Mission button (host only, enabled when all ready)
- Currency and progression displays (load from DataSaveService)
- Kick player button (host only)
- Loading screen during teleport

**Configs:**
- `LobbyConfig.luau` (ReplicatedStorage/Configs) - UI settings, lobby capacity, Mission Place ID

## Testing Checklist
- [ ] Can create and join lobbies correctly
- [ ] Map selection respects unlock status
- [ ] Ready system works for all players
- [ ] Host can kick players without breaking lobby
- [ ] Mission starts only when all players ready
- [ ] Lobby state syncs to all clients
- [ ] Host migration works on disconnect
- [ ] Locked maps cannot be selected
- [ ] Currency and stats display correctly
- [ ] UI responsive and intuitive

## Notes
- **Place 1 Only** - This entire system runs in Lobby place
- Use XenterFace for UI page navigation
- Integrate with MapProgressionService for unlock status
- Integrate with DataSaveService for currency/stats display (cross-place data)
- Use TeleportService to send players to Mission place
- Handle teleport failures gracefully
- Difficulty 4/5: Multiplayer state management, host migration, TeleportService integration, UI complexity

---

# Task 10: Mission Flow System - Difficulty: 4/5

## Overview
Manages mission lifecycle in Place 2 (Mission place): receive teleport data, generate map, spawn players and truck, track mission state, handle disconnections, and teleport players back to lobby on completion.

## Functionality Requirements

### Place 2 - Mission Place
**IMPORTANT:** This system runs in Place 2 (Mission place). Players are teleported here from Lobby.

### Mission Initialization (Place 2)
- Players arrive via TeleportService from Place 1
- Receive TeleportData containing: map ID, difficulty, player list
- Generate map using MapGenerationService based on map ID
- Spawn truck at map entry point
- Spawn all players at truck location
- Initialize mission state (quota at $0, timer, difficulty settings)
- Spawn enemies via EnemyService
- Load player profiles from DataSaveService (cross-place persistence)

### Mission State Management
- Track mission phase: Active, Extracting, Completed, Failed
- Track participating players
- Track mission time elapsed
- Coordinate with QuotaService, ExtractionSystem

### Truck Spawning
- Spawn truck model at map entry point
- Truck has deposit zone (proximity trigger)
- Truck is indestructible, always accessible

### Player Disconnection Handling
- Player disconnects during mission → Drop carried artifacts at last position
- Remove player from active player list
- If all players disconnect → Clean up mission, shut down server
- If some players disconnect before extraction → Remaining players can still complete

### Mission End Transition
- On success or failure → Show results screen (2-3 second delay)
- Award currency if successful (save to DataSaveService - persists across places)
- Unlock next map if applicable (save to DataSaveService)
- Use TeleportService to return all players to Place 1 (Lobby)
- Clean up mission (despawn map, enemies, artifacts)
- After all players teleported back, server can shut down

## Edge Cases to Handle
- Map generation fails → Retry, if still fails teleport players back to lobby with error message
- All players disconnect before mission starts → Cancel mission, shut down server
- Server crashes mid-mission → Mission progress lost (acceptable, no data saved mid-mission)
- Player disconnects right as extraction happens → Count as failed for that player
- Teleport back to lobby fails → Retry teleport with exponential backoff
- Players join Place 2 directly (not via teleport) → Kick with message "Join via Lobby"
- Invalid TeleportData received → Kick players back to lobby with error

## Suggested Technical Outline

**Services:**
- `MissionFlowService` (Server - Place 2) - Key methods: `:InitializeMission(teleportData)`, `:EndMission(success)`, `:HandlePlayerDisconnect(player)`, `:GetMissionState()`, `:TeleportPlayersToLobby(players, results)`

**Communication:**
- RemoteEvent: `MissionStarted` (Server → Client: load mission UI)
- RemoteEvent: `MissionEnded` (Server → Client: show results screen)

**TeleportService Integration:**
- On mission start: Read TeleportData from `player:GetJoinData().TeleportData`
- On mission end: Use `TeleportService:TeleportAsync()` to return players to Place 1
- Pass mission results via TeleportData: `{ Success = true, MoneyEarned = 500, Rating = "A" }`

**UI/Client Scripting:**
- Mission HUD showing quota, time, player status
- Results screen (success/failure, money earned, rating)
- Loading screen during teleport back

**Configs:**
- `MissionFlowConfig.luau` (ServerStorage/Configs) - Lobby Place ID for return teleport

## Testing Checklist
- [ ] Mission starts correctly from lobby
- [ ] Map generates and players spawn at truck
- [ ] Mission state tracked accurately
- [ ] Player disconnections handled gracefully
- [ ] Artifacts dropped on disconnect
- [ ] Mission ends correctly on success or failure
- [ ] Players returned to lobby after mission
- [ ] Mission cleanup completes (no memory leaks)
- [ ] Currency awarded on successful completion

## Notes
- **Place 2 Only** - This system runs in Mission place
- Receives mission parameters via TeleportService TeleportData from Place 1
- Integrate with MapGenerationService (generate map)
- Integrate with EnemyService (spawn enemies)
- Integrate with QuotaService (track mission progress)
- Integrate with ExtractionSystem (listen for extraction complete)
- Integrate with DataSaveService (load profiles, award currency - cross-place persistence)
- Use TeleportService to return players to Lobby place on mission end
- Handle TeleportData validation carefully (malicious data possible)
- Difficulty 4/5: Complex state management, TeleportService integration, multiple system integration, cleanup logic

---

# Task 11: Extraction & Win/Loss System - Difficulty: 4/5

## Overview
Vote-based extraction system with dynamic countdown. Victory requires quota met + all players at truck when countdown ends. Handles failure conditions and post-mission options.

## Functionality Requirements

### Extraction Eligibility
- "Finish Mission" button available once quota met
- Button disabled until quota requirement satisfied
- Any player can press button to vote for extraction

### Dynamic Countdown System
- First vote → Start countdown timer
- Countdown duration scales based on vote ratio
- Few votes (e.g., 1/4 players) → Long countdown (allows time to collect more)
- Most votes (e.g., 3/4 players) → Short countdown (majority wants to finish)
- Formula adjusts countdown in real-time as more players vote

### Extraction Validation
- When countdown reaches zero → Check all players
- Players at truck (in deposit zone) → Successful extraction
- Players not at truck → Failed extraction for those players

### Victory Conditions
1. Quota met (validated)
2. All players returned to truck
3. Extraction countdown completed

### Failure Conditions
- **Total Party Wipe**: All players downed → Instant mission failure
- **Failed Extraction**: Countdown ends, some players not at truck → Fail for those players
- **Quota Not Met**: Cannot extract without meeting quota

### Post-Failure Options
- **Option 1**: Vote to restart same mission (requires majority vote)
- **Option 2**: Individual players can leave to lobby (no vote required)

## Edge Cases to Handle
- Player votes then disconnects → Remove from vote count, recalculate countdown
- Countdown reaches zero but server lag → Use server timestamp for authoritative countdown
- One player extracts, others fail → Only successful players get rewards
- All players vote simultaneously → Handle vote spike gracefully
- Players spam vote button → Debounce, each player votes once

## Suggested Technical Outline

**Services:**
- `ExtractionService` (Server) - Key methods: `:VoteToExtract(player)`, `:StartCountdown()`, `:UpdateCountdown()`, `:ValidateExtraction()`, `:HandleMissionEnd(success, players)`

**Communication:**
- RemoteEvent: `VoteExtract` (Client → Server: player votes to extract)
- RemoteEvent: `CountdownStarted` (Server → Client: show countdown UI)
- RemoteEvent: `CountdownUpdated` (Server → Client: update timer display)
- RemoteEvent: `ExtractionComplete` (Server → Client: mission ending)
- RemoteEvent: `RestartVote` (Client → Server: vote to restart)

**UI/Client Scripting:**
- Finish Mission button (enabled when quota met)
- Countdown timer UI when extraction initiated
- Vote count display (X/Y players voted)
- Extraction warning (time remaining, get to truck)
- Post-failure UI with restart/leave options

**Configs:**
- `ExtractionConfig.luau` (ServerStorage/Configs) - Countdown durations based on vote ratios

## Testing Checklist
- [ ] Button disabled until quota met
- [ ] Countdown starts when first player votes
- [ ] Countdown duration adjusts based on vote count
- [ ] Only players at truck successfully extract
- [ ] Victory triggers rewards and map unlock
- [ ] Failure conditions trigger correctly
- [ ] Post-failure voting works (restart or leave)
- [ ] Players who fail don't get rewards
- [ ] Edge cases handled (disconnects, lag, spam votes)

## Notes
- Integrate with QuotaService (check quota met)
- Integrate with MissionFlowService (end mission, award rewards)
- Integrate with DataSaveService (award currency to successful players)
- Integrate with MapProgressionService (unlock next map for successful players)
- Difficulty 4/5: Complex voting logic, dynamic countdown, multiplayer validation

---

# Task 12: Rating System - Difficulty: 2/5

## Overview
Post-mission performance rating (F/D/C/B/A/S) based on number of downs and artifacts collected. Displayed after successful missions.

## Functionality Requirements

### Rating Scale
- S Rank: Exceptional performance
- A Rank: Excellent performance
- B Rank: Good performance
- C Rank: Satisfactory performance
- D Rank: Poor performance
- F Rank: Minimal completion

### Rating Factors
- **Number of Downs**: Total times all players were downed during mission
- **Total Artifacts Collected**: Count of artifacts deposited (not just quota)
- Fewer downs + more artifacts = better rating

### Calculation
- Define point thresholds in config for each rank
- Weight factors (e.g., downs might be weighted more heavily than artifacts)
- Calculate total score, determine rank

### Display
- Show rating screen after successful mission
- Display breakdown: downs count, artifacts count, final rank
- Brief celebration animation/sound for high ranks

### Persistence (Optional)
- Track best rating per map per difficulty
- Display in lobby UI for bragging rights

## Edge Cases to Handle
- Perfect run (no downs, all artifacts) → Guarantee S rank
- Minimal completion (barely met quota, many downs) → F rank
- Invalid data (negative values) → Default to F rank, log error

## Suggested Technical Outline

**Services:**
- `RatingService` (Server) - Key methods: `:CalculateRating(downs, artifactsCollected)`, `:GetRankThreshold(rank)`

**Communication:**
- RemoteEvent: `ShowRating` (Server → Client: display rating screen with data)

**UI/Client Scripting:**
- Rating screen UI overlay after mission
- Show: rank letter, downs count, artifacts count
- Rank icon with color/effects
- Continue button to return to lobby

**Configs:**
- `RatingConfig.luau` (ServerStorage/Configs) - Thresholds for each rank, weighting factors

## Testing Checklist
- [ ] Rating calculated correctly based on performance
- [ ] All rank tiers achievable (F through S)
- [ ] UI displays rating clearly
- [ ] Edge cases (perfect run, minimal) handled
- [ ] Rating config can be adjusted without code changes

## Notes
- Integrate with MissionFlowService (provide downs count, artifacts collected)
- Integrate with DownStateService (track total downs)
- Integrate with QuotaService (track artifacts collected)
- Optional: Store best ratings in DataSaveService profile for leaderboards

---

# Additional Notes

## Implementation Order
Tasks are ordered logically - complete in sequence for smoothest integration:
1-2: Foundation (data + difficulty)
3-5: Core gameplay (artifacts + quota + progression)
6-8: Independent systems (enemies + down state + map generation)
9-12: Integration (lobby + mission flow + extraction + rating)

## Integration Points
Many systems depend on each other - key integration notes:
- **DifficultyService** → Used by Quota, Artifacts, Enemies
- **DataSaveService** → Used by Progression, Lobby, Extraction
- **QuotaService** → Listens to ArtifactService, enables ExtractionService
- **MissionFlowService** → Orchestrates MapGeneration, EnemyService, ExtractionService

## Testing Strategy
- Test each system independently before integration
- Use mock services during development to isolate systems
- Integration testing after multiple systems complete
- Multiplayer testing crucial for lobby, extraction, and mission flow
- Performance testing especially important for map generation and enemy AI

## Future Expansion
Systems designed to support future features:
- Shop system (uses DataSaveService currency)
- Equipment system (integrates with mission flow)
- More enemy types (extend EnemyAI architecture)
- More maps (add to MapGenerationConfig)
- Communication system (voice/text/ping) - not covered in these tasks
