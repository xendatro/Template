# Design Document Creation Guide

## Purpose

This document serves as a guide for creating comprehensive design documents. The goal is to produce clear, structured documentation that defines game systems and mechanics while maintaining focus on player experience and design intent rather than technical implementation.

## Core Philosophy

### Don't Assume - Ask and Discuss

**Critical Rule:** Never assume specific details that haven't been explicitly discussed.

- Outline the structure and framework of systems
- Ask clarifying questions to understand requirements
- Fill in specifics through iterative discussion
- Be specific about structure, NOT about content that hasn't been decided

**Example:**
- ❌ Bad: "The shop will have 5 categories with 20 items each valued between $100-$500"
- ✅ Good: "The shop system needs item categories. What categories should exist? How many items per category?"

### Implementation Notes Sections

For each system, add an "Implementation Notes" section that categorizes unknowns and decisions:

```markdown
### Implementation Notes

**Enemy Roster (Design Decision Needed):**
- Total enemy types - **NEEDS DEFINITION**
- Specific behaviors - **NEEDS DEFINITION** (at least 3-4 for initial implementation)
- Which enemies per map - **CONFIG-DRIVEN** (can adjust after)
- Enemy stats (speed, health) - **CONFIG-DRIVEN**

**Detection Systems (Config-Driven):**
- Detection types: sight, sound, proximity - **CONFIRMED**
- Specific ranges and values - **CONFIG-DRIVEN**

**Advanced AI Features:**
- Complex group behaviors - **FUTURE FEATURE** (post-launch)
```

**Categories to use:**
- **NEEDS DEFINITION** - Must be decided before implementation tasks can be written
- **CONFIG-DRIVEN** - Infrastructure can be built, specific values adjusted later
- **CONFIRMED** - Design decision is final
- **FUTURE FEATURE** - Explicitly deferred to post-launch
- **OPTIONAL FEATURE** - Nice-to-have, not required for core gameplay

This makes it crystal clear what's ready for implementation vs what needs more discussion.

### Focus on Design, Not Implementation

Describe WHAT happens from the player's perspective, not HOW it's technically implemented.

**Example:**
- ❌ Bad: "Use a configuration file with min_rooms and max_rooms parameters"
- ✅ Good: "Map size increases gradually, with early maps being smaller and later maps being larger"

The design should hint at underlying systems without explicitly detailing technical implementation.

## Input Types

The user may provide:
1. **A high-level idea** - "I want to make a horror exploration game"
2. **A detailed draft** - Structured notes about mechanics and systems
3. **Anything in between** - Partial concepts that need fleshing out

Regardless of input type, engage in conversation to refine and expand the design document together.

## Iterative System-by-System Process

### Go Through Systems in Order

1. **List all major systems** that need definition
2. **Tackle one system at a time** - don't jump around
3. **Ask focused questions** about the current system
4. **Wait for answers** before writing detailed sections
5. **Move to next system** only when current one is complete

### Question-Driven Approach

For each system, ask:
- **Structure questions:** "How many X? What categories?"
- **Mechanics questions:** "What happens when a player does Y?"
- **Edge case questions:** "What if the player tries Z?"
- **Scaling questions:** "How does this change across difficulty/progression?"

### System Completion Checklist

Before moving to the next system:
- ✅ Core mechanics are defined
- ✅ Player-facing behaviors are clear
- ✅ Edge cases are identified
- ✅ Integration with other systems is understood
- ✅ "What Needs Definition" items are listed for future discussion

## Document Structure

Each design document should be organized into clear sections:

### 1. Overview
- Game concept and core loop
- Genre and inspirations
- Player count and session structure
- Key features summary

### 2. System Sections

For each major system (maps, enemies, economy, progression, etc.):

**System Overview:**
- Brief description of the system's purpose
- How players interact with it

**Detailed Mechanics:**
- Specific rules and behaviors
- Player actions and outcomes
- Numerical values (when decided)

**Implementation Notes:**
- What NEEDS DEFINITION before tasks can be written
- What's CONFIG-DRIVEN (values can be adjusted later)
- What's CONFIRMED as design decisions
- What's FUTURE FEATURE (out of scope)
- What's OPTIONAL FEATURE (nice-to-have)

**Examples of Systems:**
- Map/Level System
- Combat/Enemy System
- Economy/Currency System
- Progression/Unlock System
- Multiplayer/Social System
- UI/Menu System
- Win/Loss Conditions

### 3. Technical Architecture

**CRITICAL: Document any platform-specific architecture decisions early**

For Roblox games, specify:
- **Single-place or multi-place?** (e.g., separate lobby and mission places)
- **Networking model** (client-server, how data syncs)
- **Data persistence** (what persists across sessions/places)

Example:
```markdown
## Technical Architecture

### Multi-Place Structure
This game uses two separate Roblox places:
- **Place 1 (Lobby):** Map selection, party management, progression
- **Place 2 (Mission):** Gameplay, procedural generation, combat

Players teleport between places via TeleportService. Player data persists across both places using DataStores.
```

### 4. Integration Points

How systems connect and affect each other:
- Does the economy affect progression?
- Do enemies interact with the map system?
- How does multiplayer affect other systems?
- What data needs to persist between sessions/places?

## Writing Style Guidelines

### Be Clear and Concise

- Use bullet points for lists of features/mechanics
- Use subheadings to organize complex systems
- Avoid jargon unless necessary
- Write from the player's perspective

### Show Progression and Scaling

When systems scale, show the pattern:
```markdown
**Size Progression:**
- Maps 1-3: Small scale
- Maps 4-6: Medium scale
- Maps 7-8: Large scale
```

### Indicate Uncertainty and Priority Appropriately

Use consistent labels in Implementation Notes:
- **NEEDS DEFINITION** - Must decide before writing tasks
- **CONFIG-DRIVEN** - Can be adjusted after implementation
- **CONFIRMED** - Design decision is final
- **FUTURE FEATURE** - Explicitly out of scope
- **OPTIONAL FEATURE** - Nice-to-have, not required

Use examples with "[e.g., ...]" when illustrating possibilities without committing to specifics.

## Example System Documentation

### Example: Artifact Collection System

**Overview:**
Artifacts are collectible items scattered throughout maps. Players gather them and return them to a central location to meet mission objectives.

**Collection Mechanics:**
- Players can carry up to 3 artifacts at a time
- No weight system - all artifacts equal for carrying purposes
- No movement penalties from carrying artifacts
- Players can drop artifacts to pick up different ones
- Dropped artifacts remain where placed

**Artifact Types:**
- Game features an index/catalog of different artifact types
- Players discover various artifacts across missions
- Encourages collection and exploration

**Implementation Notes:**
- **Artifact Infrastructure:** Core collection system - **CONFIRMED**
- **Specific Artifact Types:** List of actual artifacts - **CONFIG-DRIVEN** (content work)
- **Artifact Values:** Specific monetary values - **CONFIG-DRIVEN** (balancing work)
- **Index UI Display:** How index appears to players - **NEEDS DEFINITION**

---

### Example: Map System (Procedural)

**Overview:**
8 unique maps that players unlock sequentially. Each map is procedurally generated but maintains thematic consistency.

**Progression:**
```
Map 1 → Map 2 → Map 3 → Map 4 → Map 5 → Map 6 → Map 7 → Map 8
```

**Unlock Requirements:**
- Complete previous map successfully
- Can be completed on any difficulty
- Maps remain unlocked permanently

**Scale Progression:**
- Maps 1-3: Small to medium, gradual increase
- Maps 4-6: Medium scale
- Maps 7-8: Large scale

**Room Types:**
Each map contains procedurally arranged rooms:
- Small rooms (quick to search, low value)
- Large rooms (time consuming, multiple artifacts)
- Hallways and connectors
- Staircases (in multi-floor maps)
- Key rooms/vaults (high value, dangerous)

**Procedural Generation:**
- Different layout each playthrough
- Core structure remains recognizable
- Room templates connected by theme-specific rules
- Landmark consistency for navigation learning

**Implementation Notes:**
- **Procedural System:** Room-based generation approach - **CONFIRMED**
- **Map Count & Progression:** 8 maps, sequential unlock - **CONFIRMED**
- **Specific Themes:** Visual themes for each map - **CONFIG-DRIVEN** (content work)
- **Room Templates:** Actual room designs - **CONFIG-DRIVEN** (content work)
- **Spawn Rules:** Artifact/enemy density per map - **CONFIG-DRIVEN** (balancing work)

---

## Common Pitfalls to Avoid

### ❌ Over-Specification Too Early
Don't fill in details that haven't been discussed:
- Specific numerical values when only concepts are defined
- Exact item lists when categories aren't finalized
- Technical implementation details in design docs

### ❌ Assuming Requirements
Don't make assumptions about what the user wants:
- "Players will obviously want X feature"
- "This clearly needs Y mechanic"
- Always confirm through questions

### ❌ Skipping Edge Cases
Don't forget to address:
- What happens when a system fails?
- What if a player does something unexpected?
- What if all players are AFK?
- What about disconnections?

### ❌ Forgetting Integration
Don't design systems in isolation:
- How does this affect other systems?
- What data needs to persist?
- Does this work in multiplayer?

## Working with Partial Information

It's common to not have all details from the start. Use Implementation Notes to categorize:

**When themes/content aren't decided:**
```markdown
### Map Themes

Each map will feature:
- Unique visual identity
- 2-5 enemy types
- Appropriate quota for difficulty
- Balanced room distribution

### Implementation Notes
- **Map Infrastructure:** Procedural generation system - **CONFIRMED**
- **Specific Themes:** Visual themes for 8 maps - **CONFIG-DRIVEN** (content work)
- **Room Templates:** Actual room designs per theme - **CONFIG-DRIVEN** (content work)
```

**When values need testing:**
```markdown
### Difficulty Scaling

Difficulty affects:
- Enemy behavior (aggression, speed, detection)
- Quota requirements
- Artifact values
- Environmental factors

### Implementation Notes
- **Difficulty System:** Multiplier-based scaling - **CONFIRMED**
- **Specific Multipliers:** Exact values per difficulty - **CONFIG-DRIVEN** (balancing work)
- **Advanced Mechanics:** Nightmare-specific features - **FUTURE FEATURE**
```

**When features are deferred:**
```markdown
### Equipment System

Players will be able to purchase equipment in the lobby shop.

### Implementation Notes
**PRIORITY: LOW - Not required for initial gameplay**
- Equipment system - **FUTURE FEATURE** (post-launch)
- Shop integration - **FUTURE FEATURE**
- Can be added after core gameplay without affecting other systems
```

## Preparing for Task Creation

The design doc will be used to generate implementation tasks. Ensure it provides:

### What Task Writers Need

**1. Clear Scope Boundaries**
- What's in scope for initial implementation?
- What's explicitly deferred as FUTURE FEATURE?
- What's OPTIONAL vs required?

**2. System Infrastructure vs Content**
- Mark systems where infrastructure can be built but content comes later
- Example: "Artifact system infrastructure ready, specific artifact list is content work"

**3. Technical Architecture**
- Document multi-place structure (if applicable)
- Specify networking/data persistence requirements
- Note platform-specific considerations (Roblox, Unity, etc.)

**4. Integration Clarity**
- How do systems communicate?
- What data flows between systems?
- What persists vs what's session-based?

**5. Edge Cases**
- Disconnection handling
- Failure states
- Multiplayer edge cases
- Invalid input handling

### Final Checklist

Before considering a design document complete:

1. **Review each system** for completeness
2. **Categorize all "Implementation Notes"** with proper labels (NEEDS DEFINITION, CONFIG-DRIVEN, etc.)
3. **Document technical architecture** (places, networking, persistence)
4. **Verify system integration points** are documented
5. **Confirm player experience is clear** throughout
6. **Check that edge cases are addressed** or noted
7. **Add final section:** "Implementation Priorities & Task Readiness" (see below)

### Implementation Priorities Section

At the end of the design doc, add a summary:

```markdown
## Implementation Priorities & Task Readiness

### Ready for Implementation (Task-Ready)
These systems have sufficient definition:
- ✅ System A - Core mechanics fully defined
- ✅ System B - Infrastructure approach clear
[etc.]

### Needs Design Decisions (Before Tasks)
These require decisions before task writing:
- ⚠️ System X - Need to define specific behavior types
- ⚠️ System Y - Need to choose between approaches
[etc.]

### Content-Driven (Can Implement Infrastructure)
Infrastructure ready, content added later:
- 📦 System P - Infrastructure ready, specific items are content
- 📦 System Q - Infrastructure ready, specific values are balancing
[etc.]

### Future Features (Not Initial Implementation)
Explicitly deferred:
- 🔮 Feature A - Post-launch
- 🔮 Feature B - Optional expansion
[etc.]

### Config-Driven Values (Balancing After Implementation)
Can be adjusted without code changes:
- 🎛️ All numerical values (speeds, costs, multipliers)
- 🎛️ Spawn rates and distributions
[etc.]
```

This summary helps task writers quickly understand what's ready vs what needs more work.

---

## Summary: The Approach

1. **Start with questions** - understand before writing
2. **Structure first, content second** - outline systems before filling details
3. **One system at a time** - complete each before moving on
4. **Categorize uncertainties** - use Implementation Notes with proper labels
5. **Document architecture** - specify technical structure (places, networking, etc.)
6. **Focus on design** - describe player experience, not code implementation
7. **Prepare for tasks** - add Implementation Priorities section at end
8. **Iterate and refine** - expect revisions as systems interact

This approach ensures design documents are:
- **Accurate** - only containing confirmed information
- **Clear** - focused on player experience and design intent
- **Task-ready** - properly categorized for implementation planning
- **Flexible** - ready for iteration and refinement
- **Complete** - addressing all necessary systems without premature detail

## The Workflow

**Step 1: Design Doc Creation** (this guide)
↓
**Step 2: Task Generation** (using TASK.md)
↓
**Step 3: Implementation** (programmers build the systems)

Your design doc is the bridge between idea and implementation. Make it count!

---

*Reference this guide at the start of every design document conversation to maintain consistency and quality.*