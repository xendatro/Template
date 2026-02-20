# Abandoned Building Exploration Game - Design Document

## Game Overview

**Genre:** Co-op Horror Extraction Game
**Players:** 1-4 players
**Core Loop:** Explore procedurally-generated abandoned buildings → Collect artifacts → Return to truck → Meet quota → Extract

**Inspiration:**
- TikTok/Instagram abandoned building exploration content
- Lethal Company (procedural generation, extraction mechanics)
- Phasmophobia (horror atmosphere, co-op tension)

---

## Core Gameplay Loop

1. **Pre-Mission (Lobby)**
   - Select map from unlocked maps
   - Choose difficulty mode (Normal/Hard/Nightmare)
   - [Future: Purchase equipment]

2. **Arrival**
   - Truck arrives at abandoned building
   - Team spawns outside truck

3. **Exploration & Collection**
   - Enter building and explore procedurally-generated interior
   - Find and collect artifacts scattered throughout
   - Avoid/manage enemy encounters
   - Return artifacts to truck to deposit them

4. **Quota Management**
   - Artifacts have monetary value
   - Must reach required quota amount to be able to extract
   - Team decides when to extract (meet minimum or push for more)

5. **Extraction**
   - Once quota is met, team can extract
   - [All players must return to truck]

6. **Post-Mission**
   - Mission summary and team rating
   - Money awarded
   - Map unlock (if applicable)

---

## Map System

### Overview
- **Total Maps:** 8 unique themed locations
- **Generation:** Procedurally generated with theme-specific constraints
- **Progression:** Sequential unlocking system
- **Selection:** Choose from unlocked maps in lobby

### Map Progression & Unlocking

**Sequential Unlock Chain:**
```
Map 1 → Map 2 → Map 3 → Map 4 → Map 5 → Map 6 → Map 7 → Map 8
```

**Unlock Requirements:**
- Complete the previous map successfully (meet quota and extract)
- Can be completed on any difficulty mode
- Once unlocked, maps remain available permanently
- Unlocked maps can be replayed at any time

### Map Scale & Complexity

**Size Progression:**
- **Maps 1-3:** Small to medium scale, gradual size increase
- **Maps 4-6:** Medium scale, moderate complexity
- **Maps 7-8:** Large scale, most expansive layouts

**Layout Complexity:**
- Early maps (1-3) feature simpler, more straightforward layouts
- Later maps (4-8) introduce more complex navigation and branching paths
- Complexity increases gradually to maintain accessibility

**Verticality:**
- Early maps (1-6) are primarily single or two-floor structures
- Later maps (7-8) feature significant vertical exploration with multiple floors

### Room Structure & Types

Each map is composed of procedurally-arranged rooms of different types:

#### Small Rooms
- Compact spaces that can be searched quickly
- Typically contain 1-2 low-value artifacts
- Lower risk, faster to clear
- Examples: offices, closets, bedrooms, storage rooms

#### Large Rooms
- Spacious areas requiring more time to search thoroughly
- May contain multiple artifacts of varying value
- Higher risk due to exposure and enemy patrol routes
- Examples: lobbies, cafeterias, warehouses, atriums

#### Hallways & Connectors
- Transitional spaces linking rooms together
- May have branching paths and intersections
- Occasional artifacts along the way
- Primary navigation routes through the building

#### Staircases
- Vertical connectors in multi-floor maps
- Critical chokepoints for navigation
- Can be high-risk areas for enemy encounters

#### Key Rooms (Vault Rooms)
- Special high-value locations within each map
- Contain rare or legendary artifacts
- Often positioned deep within the building or in dangerous areas
- Require strategic planning to access and extract from safely
- Limited quantity per map (1-3 key rooms depending on map size)

### Procedural Generation Approach

**Generation Philosophy:**
- Each playthrough generates a different layout
- Layouts remain somewhat recognizable within the same map
- Core structure and "feel" of each map's theme is preserved
- Strategic locations (entry, key rooms) vary but maintain logical placement

**Room Assembly:**
- Maps are built from pre-designed room templates
- Rooms are connected according to theme-specific rules
- Total room count varies based on map scale (small maps: fewer rooms, large maps: more rooms)
- Balance between small rooms, large rooms, and connectors ensures pacing

**Landmark Consistency:**
- Each map has recognizable structural elements that appear consistently
- Players can learn general navigation strategies without memorizing exact layouts
- Replayability maintained through varied connections and room arrangements

### Entry & Exit Points

**Truck Positioning:**
- Truck always parks at the main entrance of the building
- Single entry/exit point for all players
- Entry point is clearly visible and accessible from truck
- Creates clear risk/reward dynamic (deeper into building = more travel time to deposit)

### Map-Specific Elements

While themes and specific narratives are still to be determined, each map will feature:
- **Unique Visual Identity:** Distinct abandoned building aesthetic
- **Enemy Roster:** 2-5 enemy types specific to that map
- **Quota Requirements:** Difficulty-appropriate monetary goal
- **Room Distribution:** Appropriate balance of room types for map scale
- **Artifact Density:** Placement supports quota without feeling too sparse or too abundant

### Difficulty Scaling Across Maps

As players progress from Map 1 to Map 8:
- Map scale increases (more rooms to explore)
- Layout complexity increases (more branching paths, verticality)
- Quota requirements increase
- Enemy variety increases (more enemy types per map)
- Overall challenge curve climbs steadily

---

## Enemy System

### Core Concept
Enemies are hostile entities that inhabit the abandoned buildings. All enemies share the same ultimate goal: to kill players. However, they employ different behaviors and methods to achieve this goal, requiring players to adapt their strategies.

### Enemy Design Philosophy

**Shared Objective:**
- All enemies are lethal threats attempting to kill players
- No "friendly" or neutral entities
- Every enemy encounter is dangerous

**Behavioral Variety:**
- Enemies use different methods to hunt and kill players
- Behaviors may overlap between different enemy types (e.g., multiple enemies might chase, but in different ways)
- Different behaviors create different tactical challenges

**Enemy Distribution Across Maps:**
- Each map features a selection of enemy types (can be 1 or multiple)
- Enemy types are not necessarily unique to a single map
- The same enemy type may appear in multiple maps throughout the story
- Later maps may reintroduce enemies from earlier maps alongside new ones
- Enemy combinations per map create unique challenge profiles

### Behavior Examples (From Initial Notes)

**Chase Behavior:**
- Actively pursues players when detected
- Requires players to break line of sight or create distance

**Weeping Angel Behavior:**
- Only moves when not being observed
- Forces players to maintain visual contact while retreating

**Blind/Sound-Based Behavior:**
- Cannot see players but tracks sound
- Requires players to move quietly and strategically

**[Additional behaviors to be defined]**

### Player Down State & Revival

**Encounter Result:**
- When an enemy successfully attacks a player, that player enters a "down state"
- Downed players are incapacitated but not permanently dead

**Down State Mechanics:**
- **Crawling:** Downed players can crawl around slowly
- **Revival:** Teammates can revive downed players
- **Teamwork:** Revival requires a teammate to reach the downed player
- **Artifacts:** Artifacts carried by downed players are dropped at their location

**Total Party Wipe:**
- If all players are downed simultaneously, the mission fails
- No recovery possible once entire team is down (no one left to revive)

### Implementation Notes

**Enemy Roster (Design Decision Needed):**
- Total number of unique enemy types across all 8 maps - **NEEDS DEFINITION**
- Specific behaviors for each enemy type - **NEEDS DEFINITION** (at least 3-4 behavior types for initial implementation)
- Which enemies appear on which maps - **CONFIG-DRIVEN** (can be adjusted after implementation)
- Specific stats (speed, health, damage) - **CONFIG-DRIVEN**

**Detection & Engagement (Config-Driven):**
- Detection types: Sight-based, sound-based, proximity-based - **IMPLEMENTED** as different enemy classes
- Specific values (sight range, sound radius, FOV) - **CONFIG-DRIVEN**
- Attack damage, cooldowns - **CONFIG-DRIVEN**
- Chase speed, pathfinding parameters - **CONFIG-DRIVEN**

**Down State Mechanics (Config-Driven):**
- Revival time/duration required - **CONFIG-DRIVEN** (suggest 3-5 seconds)
- Down state timer (bleed-out mechanic) - **OPTIONAL FEATURE** (can implement without this initially)
- Downed player crawl speed - **CONFIG-DRIVEN**
- Player communication: Yes, downed players can communicate normally - **CONFIRMED**
- Revival interruption: Yes, moving away cancels revival - **CONFIRMED**

**Difficulty Scaling (Config-Driven):**
- Enemies affected by difficulty multipliers from DifficultyService
- Speed, detection range, aggression modified by config multipliers
- No spawning of additional enemies (just stat changes) - **DESIGN DECISION**

---

## Artifact & Economy System

### Artifact Collection System

**Core Concept:**
Artifacts are valuable items scattered throughout abandoned buildings. Players must collect and return them to the truck to meet the mission quota.

**Artifact Index System:**
- The game features an index/catalog of different artifact types
- Players can discover and collect various artifacts across missions
- Encourages exploration and completionist gameplay
- Finding all different artifact types adds a collection meta-game

### Carrying Mechanics

**Inventory Capacity:**
- Players can carry up to **3 artifacts** at a time
- No weight system - all artifacts are treated equally for carrying purposes
- No movement speed penalty from carrying artifacts

**Item Management:**
- Players can drop artifacts to pick up different ones
- Dropped artifacts remain where they were dropped
- Can return later to retrieve dropped items
- Strategic decisions: carry common items now or drop them for rarer finds?

### Quota System

**Mission Quota:**
- Each mission has a required monetary quota that must be met
- Team must deposit enough artifacts to reach the quota before extracting
- Quota is a shared team goal - all players contribute to the same total

**Quota Scaling:**
- **Map Progression:** Quotas increase as players progress through maps (Map 1 < Map 2 < ... < Map 8)
- **Difficulty Modes:** Quotas scale with difficulty (Normal < Hard < Nightmare)
- Higher quotas require more artifacts or higher-value artifacts

**Exceeding Quota:**
- Teams can collect more than the required quota
- Excess money collected beyond quota = bonus money
- No cap on how much can be collected
- Risk/reward: push for more money or extract safely once quota is met?

### Money & Economy

**Money Flow:**

**During Mission:**
- Mission starts with $0 collected
- Each deposited artifact adds to the mission total
- Team shares a collective mission total (e.g., quota = $400, everyone contributes to reaching $400)

**Mission Completion:**
- If the mission is successful (quota met, team extracts), **each player receives the full mission total individually**
  - Example: Team collects $500 total, each player gets $500 added to their personal money
- If the mission fails, no money is earned (mission total is lost)
- Players never lose existing money - only fail to gain new money

**Persistent Money:**
- Money earned from successful missions accumulates in each player's account
- Carries over between missions
- Can be spent in the lobby shop [Future Feature]
- Each player tracks their own total money earned

**Team vs Individual:**
- **In-Mission:** Shared quota and collection pool (team effort)
- **Post-Mission:** Individual rewards (everyone gets the full amount if successful)
- Encourages teamwork without splitting rewards

### Artifact Distribution

Artifacts are generally placed throughout the map with consideration for risk/reward:
- Higher-value artifacts tend to be in more dangerous or deeper locations
- Key rooms contain rare/valuable artifacts
- Balance ensures quota is achievable without requiring total map exploration
- Specific distribution and spawn rules to be determined per map

---

## Difficulty Modes

### Three Modes
**Normal:** Standard experience
**Hard:** Increased challenge and rewards
**Nightmare:** Maximum difficulty

### Difficulty Affects (Config-Driven)
- **Artifact Values:** Higher values on harder difficulties (multiplier applied)
- **Quota Requirements:** Higher quotas on harder difficulties (multiplier applied)
- **Enemy Behavior:** Speed, detection range, aggression (multipliers applied)
- **Environmental Factors:** Brightness/lighting levels (optional feature)
- **Rewards:** Money multipliers on harder difficulties

### Implementation Notes
- **Multiplier Values:** Config-driven, can be balanced after implementation
- **Difficulty Scaling:** Stat multipliers only, no additional enemy spawns - **DESIGN DECISION**
- **Nightmare-Specific Mechanics:** Not planned for initial implementation - **FUTURE FEATURE**
- **Environmental Changes:** Optional, not required for core difficulty system - **OPTIONAL FEATURE**

---

## Lobby System

### Lobby Purpose
Safe hub where players prepare for missions before embarking on expeditions.

### Multi-Place Architecture
**IMPORTANT: This game uses a two-place architecture (classic Roblox style):**
- **Place 1 (Lobby):** Main menu, map selection, party management, progression display
- **Place 2 (Mission):** Procedurally-generated buildings, gameplay, combat, extraction

Players start in the Lobby place. When the host starts a mission, all players are teleported to the Mission place. After mission completion (success or failure), players are teleported back to the Lobby place.

### Lobby Structure
- **3D Explorable Space:** Players can walk around the lobby
- **2D UI Overlays:** Menu interfaces for selection and management
- Combination of physical space and functional UI elements
- **Single Place:** All lobby functionality exists in Place 1 only

### Lobby Features

**Map Selection Interface:**
- Browse and select from unlocked maps
- Choose difficulty mode (Easy/Normal/Hard)
- View map information before selection

**Map Information Display:**
- Map name
- Enemy types introduced in this map
- Difficulty modes available (Easy, Normal, Hard)
- Lock/unlock status
- [Possibly more info: best rating, previous completion stats, quota amount]

**Party Management:**
- Host can create public or private lobbies
- Host can kick players
- Players can join via lobby browser or invite
- Ready-up system before mission launch

**Progression Display:**
- Current total money
- Maps unlocked progress (X/8)
- Statistics and achievements
- Player account information

**[Future] Shop System:**
- Purchase equipment with earned money
- Browse and equip items for missions

---

## Win/Loss Conditions

### Victory Conditions

**Requirements for Mission Success:**
1. **Quota Met:** Team must deposit enough artifacts to meet the required quota
2. **All Players Extract:** Every player must return to the truck and extract successfully
3. **Extraction Confirmed:** Extraction process must complete (see Extraction System below)

### Extraction System

**Finish Mission Button:**
- Button becomes available once quota is met
- Any player can press the "Finish Mission" button
- Pressing the button initiates an extraction countdown

**Dynamic Countdown Timer:**
The countdown duration adjusts based on how many players have voted to finish:

- **Purpose:** Balance between preventing AFK players from blocking extraction and allowing players who want to continue collecting
- **Mechanism:** Countdown duration decreases as more players vote to finish
- **Threshold System (Config-Driven):**
  - Few players voted (e.g., 1/4): Long countdown (e.g., 60 seconds - allows time to collect more)
  - Half players voted (e.g., 2/4): Medium countdown (e.g., 30 seconds)
  - Most players voted (e.g., 3/4): Short countdown (e.g., 15 seconds - majority wants to finish)
  - **Formula:** Config defines countdown duration per vote ratio bracket
  - Specific timing values are **CONFIG-DRIVEN** and can be balanced after testing

**Extraction Completion:**
- When countdown reaches zero, mission ends
- All players must be at the truck to successfully extract
- Players not at truck when countdown ends fail the mission

### Loss Conditions

**Total Party Wipe:**
- All players are downed simultaneously
- Mission fails immediately
- No money earned, no progression

**Failed Extraction:**
- Quota met but not all players made it to truck before extraction completed
- Players who didn't extract fail the mission

**Partial Success:**
- If quota is NOT met, there is no partial reward
- Total loss - no money awarded
- Mission must be restarted or abandoned

### Failure Consequences

**No Money Loss:**
- Players never lose existing money on failed missions
- Only fail to gain new money from that mission

**No Progression:**
- Failed missions don't count toward map unlocks
- Must successfully complete to unlock next map

### Post-Loss Options

**Option 1: Restart Mission (Vote-Based)**
- Team votes to restart the same mission (same map + difficulty)
- Vote requires majority of remaining players (>50%)
- Fresh procedural generation (new layout, different seed)
- Vote timeout: 30 seconds, auto-return to lobby if not enough votes - **CONFIG-DRIVEN**

**Option 2: Return to Lobby (Individual)**
- Any player can choose to leave and return to lobby at any time
- No vote required, individual decision via "Leave" button
- Does not affect other players' ability to vote for restart
- Uses TeleportService to return to Lobby place

---

## Rating System

### Overview
After each successful mission, teams receive a performance rating that evaluates how well they completed the mission.

### Rating Scale
**F → D → C → B → A → S**
- **S Rank:** Exceptional performance
- **A Rank:** Excellent performance
- **B Rank:** Good performance
- **C Rank:** Satisfactory performance
- **D Rank:** Poor performance
- **F Rank:** Minimal completion

### Rating Factors

**Number of Downs:**
- Tracks how many times players were downed during the mission
- Fewer downs = better rating
- Includes all team members' down events

**Total Artifacts Collected:**
- Measures the total number of artifacts retrieved from the map
- More artifacts = better rating
- Encourages thorough exploration beyond just meeting quota

**[Additional factors to be determined based on testing]**

### Implementation Notes
- **Rating Calculation:** Config-driven point thresholds and weights - **CONFIG-DRIVEN**
- **Rating Factors:** Start with two factors (downs, artifacts), add more later - **DESIGN DECISION**
- **Benefits:** Display only for initial implementation, rewards are **FUTURE FEATURE**
- **Rating Tracking:** Store best rating per map per difficulty - **CONFIRMED**

---

## Narrative Structure

### Approach: Hybrid Storytelling
**Overarching Plot:** Main mystery that unfolds across all 8 maps
**Location-Specific Lore:** Each map has its own environmental story

### Story Delivery Methods

**Cutscenes:**
- Brief cinematics between maps or at key moments
- Advance the overarching narrative
- Provide context for next location

**Found Notes/Documents:**
- Scattered throughout maps for players to discover
- Provide location-specific backstory and lore
- Optional to read but add depth to the world
- Can hint at enemy types or environmental dangers

**Environmental Storytelling:**
- Visual clues and scene composition tell stories
- Abandoned possessions, room arrangements, etc.
- Supports both main plot and location-specific narrative

### Narrative Importance
- Story is **not a huge part** of the game
- Primarily focused on gameplay and atmosphere
- Narrative enhances immersion but is not mandatory to enjoy the game
- Players can engage with story as much or as little as they want

### Implementation Notes
**PRIORITY: LOW - Not required for initial gameplay implementation**
- Narrative systems (cutscenes, notes, documents) - **FUTURE FEATURE**
- Overarching plot and map narratives - **CONTENT TO BE DEFINED**
- Can be added after core gameplay is complete without affecting systems

---

## Multiplayer Specifications

### Player Count: 1-4 Players
- Solo play supported
- 2-4 player co-op

### Communication
- Voice chat (proximity-based?)
- Text chat
- Ping system for marking items/enemies

### Network
- Host/join system
- Online multiplayer

### Implementation Notes
- **Host Migration:** Optional host migration OR disband lobby on host disconnect - **DESIGN DECISION NEEDED**
- **Reconnection System:** Not planned for initial implementation - **FUTURE FEATURE**
- **Disconnection Handling:** Artifacts dropped at disconnect location - **CONFIRMED**
- **Voice/Text/Ping Communication:** Not included in initial implementation tasks - **FUTURE FEATURE**

---

## Technical Implementation

### Multi-Place Architecture
The game uses two separate Roblox places:

**Place 1 - Lobby:**
- Main menu and matchmaking
- Map selection and difficulty choice
- Party management (create/join/ready)
- Progression display (currency, unlocks, stats)
- Future: Shop system

**Place 2 - Mission:**
- Procedurally-generated map instances
- All gameplay systems (artifacts, enemies, quota, extraction)
- Multiple servers can run different missions simultaneously
- Players teleported here when mission starts
- Players teleported back to Lobby on mission end

**Cross-Place Data:**
- Player data (currency, unlocks, stats) persists via DataStore/ProfileService
- Accessible in both places
- Mission parameters (map ID, difficulty, party members) passed via TeleportService data

### Procedural Generation
- Modular room-based system
- Pre-authored room templates arranged procedurally
- Theme-specific constraints and rules
- Seed-based for deterministic generation
- Happens in Place 2 when mission starts

### Configuration System
All major gameplay values stored in config files:
- Difficulty parameters
- Enemy stats
- Artifact values
- Quota requirements
- [Easy balancing without code changes]

### What Needs Definition
- Specific Place IDs for Lobby and Mission
- TeleportService options (reserved servers?)
- AI system complexity
- Audio design approach

---

## Implementation Priorities & Task Readiness

This section clarifies what's needed before tasks can be written.

### Ready for Implementation (Task-Ready)
These systems have sufficient definition to write implementation tasks:
- ✅ **Data Persistence System** - Extend DataSaveService with defined fields
- ✅ **Difficulty System** - Config-driven multiplier system
- ✅ **Artifact Collection System** - Core mechanics fully defined (specific artifacts are config-driven)
- ✅ **Quota & Deposit System** - Core mechanics fully defined
- ✅ **Map Unlock & Progression** - Sequential unlock chain defined
- ✅ **Down State & Revival** - Core mechanics defined (specific values are config-driven)
- ✅ **Lobby System** - Core flow and features defined
- ✅ **Mission Flow System** - Multi-place architecture and flow defined
- ✅ **Extraction & Win/Loss** - Dynamic countdown and conditions defined
- ✅ **Rating System** - Core calculation approach defined (thresholds are config-driven)
- ✅ **Procedural Map Generation** - High-level approach defined (room templates are content work)

### Needs Design Decisions (Before Tasks)
These require specific design decisions before implementation tasks can be written:
- ⚠️ **Enemy AI System** - Need to define 3-4 specific enemy behavior types (Chase, Weeping Angel, Blind already suggested)
- ⚠️ **Lobby Host Migration** - Decide: Host migration OR disband on disconnect

### Content-Driven (Can Implement Infrastructure)
Infrastructure can be built; specific content added later:
- 📦 **Artifact Types** - Infrastructure ready, specific artifact list is content work
- 📦 **Enemy Roster** - Infrastructure ready, specific enemy stats/distribution is content work
- 📦 **Map Themes** - Infrastructure ready, specific room templates/themes are content work
- 📦 **Difficulty Values** - Infrastructure ready, specific multipliers are balancing work

### Future Features (Not Initial Implementation)
These are explicitly deferred to post-launch or later phases:
- 🔮 **Shop System** - Future feature using earned currency
- 🔮 **Equipment System** - Future feature affecting missions
- 🔮 **Narrative System** - Cutscenes, notes, documents (optional, low priority)
- 🔮 **Communication System** - Voice chat, text chat, ping system (may use Roblox built-ins)
- 🔮 **Reconnection System** - Handle mid-mission disconnects and rejoins
- 🔮 **Advanced Difficulty Mechanics** - Nightmare-specific features beyond multipliers

### Config-Driven Values (Balancing After Implementation)
These can be adjusted without code changes:
- 🎛️ All numerical values (speeds, ranges, durations, costs, multipliers)
- 🎛️ Difficulty multipliers and scaling
- 🎛️ Quota values per map
- 🎛️ Enemy stats and detection parameters
- 🎛️ Artifact values and rarity distribution
- 🎛️ Rating thresholds and weights
- 🎛️ Extraction countdown timing
- 🎛️ Revival duration and crawl speed

---

## For Task Writers

When writing tasks from this design doc:
1. **Refer to "Implementation Notes"** sections for clarification on what's needed vs config-driven
2. **Focus on infrastructure** for content-driven systems (artifact types, enemy stats, etc. go in configs)
3. **Defer future features** - don't include shop, narrative, reconnection in initial task list
4. **Mark config-driven values** - tasks should create config files with placeholder/example values
5. **Note cross-place integration** - clearly specify which systems exist in Lobby vs Mission place