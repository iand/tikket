Feature: Ticket Listing
  As a user
  I want to list tickets in various ways
  So that I can see what work needs to be done

  Background:
    Given a clean tickets directory

  Scenario: List all tickets
    Given a ticket exists with ID "list-0001" and title "First ticket"
    And a ticket exists with ID "list-0002" and title "Second ticket"
    When I run "tikket ls"
    Then the command should succeed
    And the output should contain "list-0001"
    And the output should contain "list-0002"

  Scenario: List command alias works
    Given a ticket exists with ID "list-0001" and title "First ticket"
    When I run "tikket list"
    Then the command should succeed
    And the output should contain "list-0001"

  Scenario: List shows ticket format correctly
    Given a ticket exists with ID "list-0001" and title "My ticket"
    When I run "tikket ls"
    Then the command should succeed
    And the output should match pattern "list-0001\s+\[open\]\s+-\s+My ticket"

  Scenario: List with status filter
    Given a ticket exists with ID "list-0001" and title "Open ticket"
    And a ticket exists with ID "list-0002" and title "Closed ticket"
    And ticket "list-0002" has status "closed"
    When I run "tikket ls --status=open"
    Then the command should succeed
    And the output should contain "list-0001"
    And the output should not contain "list-0002"

  Scenario: List shows dependencies
    Given a ticket exists with ID "list-0001" and title "Main ticket"
    And a ticket exists with ID "list-0002" and title "Dep ticket"
    And ticket "list-0001" depends on "list-0002"
    When I run "tikket ls"
    Then the command should succeed
    And the output should contain "<- [list-0002]"

  Scenario: List ignores field-like lines after a rule in the body
    Given a ticket file "list-0001.md" with content
      """
      ---
      id: list-0001
      status: open
      deps: []
      ---
      # Ruled ticket

      ---
      status: closed
      """
    When I run "tikket ls"
    Then the output should match pattern "list-0001\s+\[open\]"

  Scenario: List with no tickets returns nothing
    When I run "tikket ls"
    Then the command should succeed
    And the output should be empty

  Scenario Outline: Listing commands succeed on an empty tickets directory
    When I run "tikket <command>"
    Then the command should succeed
    And the output should be empty

    Examples:
      | command |
      | ls      |
      | ready   |
      | next    |
      | blocked |
      | closed  |

  Scenario: Dep cycle succeeds on an empty tickets directory
    When I run "tikket dep cycle"
    Then the command should succeed
    And the output should be "No dependency cycles found"

  Scenario: Ready shows tickets with no deps and with closed deps
    Given a ticket exists with ID "ready-001" and title "Ready ticket"
    And a ticket exists with ID "ready-002" and title "Unblocked ticket"
    And a ticket exists with ID "ready-003" and title "Dependency"
    And ticket "ready-002" depends on "ready-003"
    And ticket "ready-003" has status "closed"
    When I run "tikket ready"
    Then the command should succeed
    And the output should contain "ready-001"
    And the output should contain "ready-002"

  Scenario: Ready excludes tickets with unclosed deps
    Given a ticket exists with ID "ready-001" and title "Blocked ticket"
    And a ticket exists with ID "ready-002" and title "Open dependency"
    And ticket "ready-001" depends on "ready-002"
    When I run "tikket ready"
    Then the command should succeed
    And the output should not contain "ready-001"
    And the output should contain "ready-002"

  Scenario: Ready shows tickets when deps are closed
    Given a ticket exists with ID "ready-001" and title "Main ticket"
    And a ticket exists with ID "ready-002" and title "Closed dependency"
    And ticket "ready-001" depends on "ready-002"
    And ticket "ready-002" has status "closed"
    When I run "tikket ready"
    Then the command should succeed
    And the output should contain "ready-001"

  Scenario: Ready excludes closed tickets
    Given a ticket exists with ID "ready-001" and title "Closed ticket"
    And ticket "ready-001" has status "closed"
    When I run "tikket ready"
    Then the command should succeed
    And the output should not contain "ready-001"

  Scenario: Ready shows priority in output
    Given a ticket exists with ID "ready-001" and title "Priority ticket"
    When I run "tikket ready"
    Then the command should succeed
    And the output should match pattern "ready-001\s+\[P2\]\[open\]\s+-\s+Priority ticket"

  Scenario: Ready sorts by priority then ID
    Given a ticket exists with ID "ready-003" and title "Low priority" with priority 3
    And a ticket exists with ID "ready-001" and title "High priority" with priority 1
    And a ticket exists with ID "ready-002" and title "Also high priority" with priority 1
    When I run "tikket ready"
    Then the command should succeed
    And the output line 1 should contain "ready-001"
    And the output line 2 should contain "ready-002"
    And the output line 3 should contain "ready-003"

  Scenario: Ready ranks a ticket by the priority of tickets that depend on it
    Given a ticket exists with ID "ready-001" and title "Unrelated" with priority 2
    And a ticket exists with ID "ready-002" and title "Epic" with priority 1
    And a ticket exists with ID "ready-003" and title "Middle" with priority 2
    And a ticket exists with ID "ready-004" and title "Leaf" with priority 3
    And ticket "ready-002" depends on "ready-003"
    And ticket "ready-003" depends on "ready-004"
    When I run "tikket ready"
    Then the command should succeed
    And the output line count should be 2
    And the output line 1 should match pattern "^ready-004\s+\[P3→P1\]\[open\]\s+-\s+Leaf$"
    And the output line 2 should match pattern "^ready-001\s+\[P2\]\[open\]"

  Scenario: Ready orders by own priority when inherited priorities tie
    Given a ticket exists with ID "ready-001" and title "Epic" with priority 0
    And a ticket exists with ID "ready-002" and title "Low child" with priority 3
    And a ticket exists with ID "ready-003" and title "High child" with priority 1
    And ticket "ready-001" depends on "ready-002"
    And ticket "ready-001" depends on "ready-003"
    When I run "tikket ready"
    Then the output line 1 should contain "ready-003"
    And the output line 2 should contain "ready-002"

  Scenario: Ready ignores the priority of closed dependents
    Given a ticket exists with ID "ready-001" and title "Unrelated" with priority 2
    And a ticket exists with ID "ready-002" and title "Closed epic" with priority 0
    And a ticket exists with ID "ready-003" and title "Leftover" with priority 3
    And ticket "ready-002" depends on "ready-003"
    And ticket "ready-002" has status "closed"
    When I run "tikket ready"
    Then the output line 1 should contain "ready-001"
    And the output line 2 should match pattern "^ready-003\s+\[P3\]\[open\]"

  Scenario: Ready inherits priority through a dependency cycle
    Given a ticket exists with ID "ready-001" and title "Cycle A" with priority 0
    And a ticket exists with ID "ready-002" and title "Cycle B" with priority 2
    And a ticket exists with ID "ready-003" and title "Below the cycle" with priority 3
    And a ticket exists with ID "ready-004" and title "Unrelated" with priority 1
    And ticket "ready-001" depends on "ready-002"
    And ticket "ready-002" depends on "ready-001"
    And ticket "ready-002" depends on "ready-003"
    When I run "tikket ready"
    Then the command should succeed
    And the output line 1 should contain "[P3→P0]"
    And the output line 2 should contain "ready-004"

  Scenario: Blocked shows tickets with unclosed deps
    Given a ticket exists with ID "block-001" and title "Blocked ticket"
    And a ticket exists with ID "block-002" and title "Blocker ticket"
    And ticket "block-001" depends on "block-002"
    When I run "tikket blocked"
    Then the command should succeed
    And the output should contain "block-001"
    And the output should contain "<- [block-002]"

  Scenario: Blocked excludes tickets with all deps closed
    Given a ticket exists with ID "block-001" and title "Unblocked ticket"
    And a ticket exists with ID "block-002" and title "Closed blocker"
    And ticket "block-001" depends on "block-002"
    And ticket "block-002" has status "closed"
    When I run "tikket blocked"
    Then the command should succeed
    And the output should not contain "block-001"

  Scenario: Blocked excludes closed tickets
    Given a ticket exists with ID "block-001" and title "Closed blocked"
    And a ticket exists with ID "block-002" and title "Blocker"
    And ticket "block-001" depends on "block-002"
    And ticket "block-001" has status "closed"
    When I run "tikket blocked"
    Then the command should succeed
    And the output should not contain "block-001"

  Scenario: Blocked shows only unclosed blockers
    Given a ticket exists with ID "block-001" and title "Blocked ticket"
    And a ticket exists with ID "block-002" and title "Open blocker"
    And a ticket exists with ID "block-003" and title "Closed blocker"
    And ticket "block-001" depends on "block-002"
    And ticket "block-001" depends on "block-003"
    And ticket "block-003" has status "closed"
    When I run "tikket blocked"
    Then the command should succeed
    And the output should contain "<- [block-002]"
    And the output should not contain "block-003"

  Scenario: Closed shows recently closed tickets
    Given a ticket exists with ID "done-0001" and title "Done ticket"
    And ticket "done-0001" has status "closed"
    When I run "tikket closed"
    Then the command should succeed
    And the output should contain "done-0001"
    And the output should contain "[closed]"
    And the output should contain "Done ticket"

  Scenario: Closed respects limit
    Given a ticket exists with ID "done-0001" and title "First done"
    And a ticket exists with ID "done-0002" and title "Second done"
    And ticket "done-0001" has status "closed"
    And ticket "done-0002" has status "closed"
    When I run "tikket closed --limit=1"
    Then the command should succeed
    And the output line count should be 1

  Scenario: Closed excludes open tickets
    Given a ticket exists with ID "done-0001" and title "Open ticket"
    When I run "tikket closed"
    Then the command should succeed
    And the output should not contain "done-0001"

  Scenario: Ready excludes in-progress tickets by default
    Given a ticket exists with ID "ready-001" and title "Open ticket"
    And a ticket exists with ID "ready-002" and title "Active ticket"
    And ticket "ready-002" has status "in_progress"
    When I run "tikket ready"
    Then the command should succeed
    And the output should contain "ready-001"
    And the output should not contain "ready-002"

  Scenario: Ready with --all includes in-progress tickets
    Given a ticket exists with ID "ready-001" and title "Open ticket"
    And a ticket exists with ID "ready-002" and title "Active ticket"
    And ticket "ready-002" has status "in_progress"
    When I run "tikket ready --all"
    Then the command should succeed
    And the output should contain "ready-001"
    And the output should contain "ready-002"

  Scenario: Next shows the highest priority ready ticket
    Given a ticket exists with ID "ready-003" and title "Low priority" with priority 3
    And a ticket exists with ID "ready-001" and title "High priority" with priority 1
    And a ticket exists with ID "ready-002" and title "Blocked high priority" with priority 0
    And a ticket exists with ID "ready-004" and title "Blocker in progress" with priority 3
    And ticket "ready-004" has status "in_progress"
    And ticket "ready-002" depends on "ready-004"
    When I run "tikket next"
    Then the command should succeed
    And the output line count should be 1
    And the output should match pattern "^ready-001\s+\[P1\]\[open\]\s+-\s+High priority$"

  Scenario: Next prefers the dependencies of a higher-priority ticket
    Given a ticket exists with ID "ready-001" and title "Other work" with priority 2
    And a ticket exists with ID "ready-002" and title "Epic" with priority 1
    And a ticket exists with ID "ready-003" and title "Epic child" with priority 2
    And ticket "ready-002" depends on "ready-003"
    When I run "tikket next"
    Then the output should match pattern "^ready-003\s+\[P2→P1\]\[open\]\s+-\s+Epic child$"

  Scenario: Next respects filters
    Given a ticket exists with ID "ready-001" and title "Mine" with priority 3
    And a ticket exists with ID "ready-002" and title "Theirs" with priority 1
    And ticket "ready-001" has field "assignee" with value "agent-1"
    When I run "tikket next -a agent-1"
    Then the command should succeed
    And the output should contain "ready-001"

  Scenario Outline: Tag filter matches one whole tag
    Given a ticket exists with ID "tag-0001" and title "UI work"
    And a ticket exists with ID "tag-0002" and title "UIX work"
    And a ticket exists with ID "tag-0003" and title "Untagged"
    And ticket "tag-0001" has field "tags" with value "[ui, backend]"
    And ticket "tag-0002" has field "tags" with value "[uix]"
    When I run "tikket ls <filter>"
    Then the command should succeed
    And the output should contain "tag-0001"
    And the output should not contain "tag-0002"
    And the output should not contain "tag-0003"

    Examples:
      | filter   |
      | -T ui    |
      | --tag=ui |

  Scenario Outline: Type filter lists only tickets of that type
    Given a ticket exists with ID "type-0001" and title "A task"
    And a ticket exists with ID "type-0002" and title "A bug"
    And ticket "type-0002" has field "type" with value "bug"
    When I run "tikket <command> <filter>"
    Then the command should succeed
    And the output should contain "type-0002"
    And the output should not contain "type-0001"

    Examples:
      | command | filter     |
      | ls      | -t bug     |
      | ls      | --type=bug |
      | ready   | -t bug     |
      | next    | -t bug     |

  Scenario Outline: Priority filter matches one priority exactly
    Given a ticket exists with ID "prio-0000" and title "Urgent" with priority 0
    And a ticket exists with ID "prio-0001" and title "High" with priority 1
    And a ticket exists with ID "prio-0002" and title "Normal" with priority 2
    When I run "tikket ls <filter>"
    Then the command should succeed
    And the output should contain "prio-0001"
    And the output should not contain "prio-0000"
    And the output should not contain "prio-0002"

    Examples:
      | filter       |
      | -p 1         |
      | --priority=1 |

  Scenario: Ready filters on inherited priority
    Given a ticket exists with ID "ready-001" and title "Epic" with priority 1
    And a ticket exists with ID "ready-002" and title "Leaf" with priority 3
    And a ticket exists with ID "ready-003" and title "Unrelated" with priority 3
    And ticket "ready-001" depends on "ready-002"
    When I run "tikket ready -p 1"
    Then the command should succeed
    And the output should contain "ready-002"
    And the output should not contain "ready-003"

  Scenario: Blocked and closed filter on the ticket's own priority
    Given a ticket exists with ID "block-001" and title "Blocked P1" with priority 1
    And a ticket exists with ID "block-002" and title "Blocked P3" with priority 3
    And a ticket exists with ID "block-003" and title "Blocker" with priority 2
    And a ticket exists with ID "done-0001" and title "Done P1" with priority 1
    And a ticket exists with ID "done-0002" and title "Done P3" with priority 3
    And ticket "block-001" depends on "block-003"
    And ticket "block-002" depends on "block-003"
    And ticket "done-0001" has status "closed"
    And ticket "done-0002" has status "closed"
    When I run "tikket blocked -p 3"
    Then the command should succeed
    And the output should contain "block-002"
    And the output should not contain "block-001"
    When I run "tikket closed -p 1"
    Then the command should succeed
    And the output should contain "done-0001"
    And the output should not contain "done-0002"

  Scenario Outline: Listing filters reject invalid types and priorities
    Given a ticket exists with ID "list-0001" and title "First"
    When I run "tikket <command> <filter>"
    Then the command should fail
    And the output should contain "<error>"

    Examples:
      | command | filter       | error                        |
      | ls      | -t story     | Error: invalid type 'story'  |
      | next    | --type=story | Error: invalid type 'story'  |
      | ready   | -p 5         | Error: invalid priority '5'  |
      | closed  | --priority=x | Error: invalid priority 'x'  |

  Scenario Outline: Listing filters without a value report an error
    Given a ticket exists with ID "list-0001" and title "First"
    When I run "tikket <command> <flag>"
    Then the command should fail
    And the output should contain "Error: <flag> needs a value"

    Examples:
      | command | flag |
      | ls      | -T   |
      | ls      | -a   |
      | ready   | -T   |
      | next    | -T   |
      | blocked | -a   |
      | closed  | -T   |
      | ls      | -t   |
      | ready   | -p   |
      | blocked | -t   |
      | closed  | -p   |

  Scenario: Next with nothing ready prints nothing
    Given a ticket exists with ID "ready-001" and title "Done"
    And ticket "ready-001" has status "closed"
    When I run "tikket next"
    Then the command should succeed
    And the output should be empty

  Scenario: Closed sorts by closed timestamp, newest first
    Given a ticket exists with ID "done-0001" and title "Closed in March"
    And a ticket exists with ID "done-0002" and title "Closed in January"
    And a ticket exists with ID "done-0003" and title "Closed in February"
    And ticket "done-0001" has status "closed"
    And ticket "done-0002" has status "closed"
    And ticket "done-0003" has status "closed"
    And ticket "done-0001" has field "closed" with value "2024-03-01T00:00:00Z"
    And ticket "done-0002" has field "closed" with value "2024-01-01T00:00:00Z"
    And ticket "done-0003" has field "closed" with value "2024-02-01T00:00:00Z"
    When I run "tikket closed"
    Then the command should succeed
    And the output line 1 should contain "done-0001"
    And the output line 2 should contain "done-0003"
    And the output line 3 should contain "done-0002"

  Scenario: Closed lists tickets without a timestamp after timestamped ones
    Given a ticket exists with ID "done-0001" and title "Legacy close"
    And a ticket exists with ID "done-0002" and title "Recorded close"
    And ticket "done-0001" has status "closed"
    And ticket "done-0002" has status "closed"
    And ticket "done-0002" has field "closed" with value "2024-01-01T00:00:00Z"
    When I run "tikket closed"
    Then the output line 1 should contain "done-0002"
    And the output line 2 should contain "done-0001"

  Scenario: Closed limit applies after filtering
    Given a ticket exists with ID "done-0001" and title "Closed ticket"
    And ticket "done-0001" has status "closed"
    And 120 open tickets exist
    When I run "tikket closed --limit=5"
    Then the command should succeed
    And the output should contain "done-0001"

  Scenario: Closed shows resolution
    Given a ticket exists with ID "done-0001" and title "Dropped"
    When I run "tikket close done-0001 -r wontfix"
    And I run "tikket closed"
    Then the output should match pattern "done-0001\s+\[wontfix\]\s+-\s+Dropped"

  Scenario: Browse lists epics first with children indented under their parent
    Given a ticket exists with ID "br-a-loose" and title "Loose ticket"
    And a ticket exists with ID "br-z-epic" and title "Big epic"
    And ticket "br-z-epic" has field "type" with value "epic"
    And a ticket exists with ID "br-m-child" and title "Child ticket" with parent "br-z-epic"
    When I run "tikket browse --print"
    Then the command should succeed
    And the output line count should be 3
    And the output line 1 should contain "Big epic (0/1)"
    And the output line 2 should contain "Child ticket"
    And the output line 3 should contain "Loose ticket"
    And the output should match pattern "br-m-child\tbr-m-child\s+open\s+task\s+P2    Child ticket"

  Scenario: Browse orders siblings by priority
    Given a ticket exists with ID "br-a" and title "Low priority" with priority 3
    And a ticket exists with ID "br-b" and title "High priority" with priority 0
    When I run "tikket browse --print"
    Then the output line 1 should contain "High priority"
    And the output line 2 should contain "Low priority"

  Scenario: Browse status filter keeps parents of matching tickets
    Given a ticket exists with ID "br-epic" and title "Epic"
    And a ticket exists with ID "br-done" and title "Done child" with parent "br-epic"
    And a ticket exists with ID "br-open" and title "Open child" with parent "br-epic"
    And ticket "br-done" has status "closed"
    When I run "tikket browse --print --status=closed"
    Then the command should succeed
    And the output line count should be 2
    And the output should contain "Epic (1/2)"
    And the output should contain "Done child"
    And the output should not contain "Open child"

  Scenario: Browse status filter accepts a comma-separated list
    Given a ticket exists with ID "br-open" and title "Open one"
    And a ticket exists with ID "br-wip" and title "Working one"
    And a ticket exists with ID "br-done" and title "Done one"
    And ticket "br-wip" has status "in_progress"
    And ticket "br-done" has status "closed"
    When I run "tikket browse --print --status=open,in_progress"
    Then the command should succeed
    And the output line count should be 2
    And the output should contain "Open one"
    And the output should contain "Working one"
    And the output should not contain "Done one"

  Scenario: Browse rejects an invalid status in a list
    When I run "tikket browse --print --status=open,bogus"
    Then the command should fail

  Scenario: Browse shows tickets with a missing parent at the top level
    Given a ticket exists with ID "br-orphan" and title "Orphan" with parent "br-gone"
    When I run "tikket browse --print"
    Then the output should match pattern "P2  Orphan"

  Scenario: Browse rejects an invalid status
    When I run "tikket browse --print --status=bogus"
    Then the command should fail

  Scenario: Browse prints nothing on an empty tickets directory
    When I run "tikket browse --print"
    Then the command should succeed
    And the output should be empty
