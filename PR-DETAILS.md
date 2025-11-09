## Overview

This PR introduces two comprehensive Clarity smart contracts that work together to track productivity patterns and attention allocation in task management systems.

## Changes

### New Contracts

#### 1. `kanban-abandonment-sensor.clar` (402 lines)

A sophisticated task tracking system that monitors the full lifecycle of work items and identifies abandonment patterns.

**Core Functionality:**
- **Task Management**: Create, start, complete, and abandon tasks with full state tracking
- **Status Transitions**: Tracks tasks through four states: Backlog, In Progress, Completed, and Abandoned
- **Temporal Tracking**: Records block heights for all state transitions and calculates durations
- **Abandonment Detection**: Automatically identifies tasks that have been "In Progress" beyond configurable thresholds
- **User Statistics**: Maintains comprehensive per-user metrics including total tasks, completion rates, and abandonment patterns
- **Historical Analysis**: Stores complete task history with sequence tracking for pattern analysis

**Key Features:**
- Configurable abandonment threshold (default: ~1 week in blocks)
- Real-time abandonment rate calculations
- Time-in-status tracking for all tasks
- Privacy-preserving (users can only modify their own tasks)

#### 2. `novelty-bias-oscillator.clar` (532 lines)

An attention tracking system that measures the tendency to jump between ideas and quantifies "shiny object syndrome" in task management.

**Core Functionality:**
- **Idea Tracking**: Create and manage ideas with novelty scores and attention time metrics
- **Attention Shift Monitoring**: Records every shift between ideas with precise timing data
- **Focus Sessions**: Automatically tracks time spent on each idea before switching
- **Bias Calculation**: Computes personalized novelty bias scores based on completion vs. creation rates
- **Pattern Analysis**: Tracks idea creation patterns across time windows
- **Behavioral Insights**: Classifies users into bias categories (Low, Medium, High, Very High)

**Key Features:**
- Window-based activity tracking (144-block windows ≈ 1 day)
- Completion ratio calculations
- Average shift interval metrics
- Per-user behavioral profiles
- Historical focus session data

### Technical Implementation

**Design Principles:**
- No cross-contract calls or traits (simplified architecture)
- Pure Clarity implementation with proper data type usage
- Comprehensive error handling with descriptive error codes
- Privacy-first: users control only their own data
- Gas-efficient state management

**Data Structures:**
- Multiple map types for efficient lookups
- Composite keys for historical tracking
- Optional types for nullable fields
- Counter-based ID generation

**Security:**
- Authorization checks on all state-changing operations
- Input validation on all public functions
- Owner-only administrative functions
- Atomic state transitions

## Testing

Both contracts have been validated with `clarinet check` and pass all syntax checks. Test scaffolding has been generated in:
- `tests/kanban-abandonment-sensor.test.ts`
- `tests/novelty-bias-oscillator.test.ts`

## Use Cases

### Kanban Abandonment Sensor
- Project managers tracking team task completion
- Individual developers monitoring their work patterns
- Organizations analyzing workflow bottlenecks
- Retrospective analysis of abandoned initiatives

### Novelty Bias Oscillator
- Measuring personal attention discipline
- Identifying patterns in idea exploration vs. execution
- Quantifying "shiny object syndrome"
- Building accountability for task completion

## Integration

These contracts can be deployed independently or used together:
- **Independent Use**: Each contract provides standalone value
- **Combined Analysis**: Cross-reference data for deeper insights into productivity patterns
- **Future Extensions**: Foundation for building dashboards, analytics tools, or DAO-based productivity systems

## Configuration

### Kanban Abandonment Sensor
- Default abandonment threshold: 1008 blocks (~1 week)
- Adjustable via `set-abandonment-threshold` (contract owner only)

### Novelty Bias Oscillator
- Novelty bias thresholds: 20 (Low), 50 (Medium), 75 (High)
- Time windows: 144 blocks (~1 day)
- Scores calculated as percentages (0-100)

## Line Count

- `kanban-abandonment-sensor.clar`: **402 lines**
- `novelty-bias-oscillator.clar`: **532 lines**
- **Total**: 934 lines of clean, well-documented Clarity code

## Next Steps

After merge:
1. Comprehensive unit test implementation
2. Integration testing on devnet
3. Documentation for contract interaction patterns
4. Example frontend integration guides
5. Gas optimization analysis

---

This implementation provides a solid foundation for blockchain-based productivity tracking, bringing transparency and verifiable metrics to personal and team task management.
