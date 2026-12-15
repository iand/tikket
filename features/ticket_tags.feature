Feature: Ticket Tags
  As a user
  I want to change single tags, filter on several and see the tags in use
  So that tags stay consistent without retyping whole lists

  Background:
    Given a clean tickets directory

  Scenario: Tag adds tags and prints the resulting list
    Given a ticket exists with ID "tag-0001" and title "Tagged"
    And ticket "tag-0001" has field "tags" with value "[ui]"
    When I run "tikket tag tag-0001 backend +urgent"
    Then the command should succeed
    And the output should be "tag-0001: [ui, backend, urgent]"
    And ticket "tag-0001" should have field "tags" with value "[ui, backend, urgent]"

  Scenario: Tag removes a tag given with a minus sign
    Given a ticket exists with ID "tag-0001" and title "Tagged"
    And ticket "tag-0001" has field "tags" with value "[ui, backend]"
    When I run "tikket tag tag-0001 -ui graphics"
    Then the command should succeed
    And the output should be "tag-0001: [backend, graphics]"

  Scenario: Tag on a ticket without tags adds the field
    Given a ticket exists with ID "tag-0001" and title "Untagged"
    When I run "tikket tag tag-0001 ui"
    Then the command should succeed
    And ticket "tag-0001" should have field "tags" with value "[ui]"

  Scenario: Removing the last tag removes the field
    Given a ticket exists with ID "tag-0001" and title "Tagged"
    And ticket "tag-0001" has field "tags" with value "[ui]"
    When I run "tikket tag tag-0001 -ui"
    Then the command should succeed
    And the output should be "tag-0001: []"
    And ticket "tag-0001" should not have field "tags"

  Scenario: Adding a tag the ticket has already does not repeat it
    Given a ticket exists with ID "tag-0001" and title "Tagged"
    And ticket "tag-0001" has field "tags" with value "[ui]"
    When I run "tikket tag tag-0001 ui"
    Then the output should be "tag-0001: [ui]"

  Scenario: Removing a tag the ticket does not have prints a note
    Given a ticket exists with ID "tag-0001" and title "Tagged"
    And ticket "tag-0001" has field "tags" with value "[ui]"
    When I run "tikket tag tag-0001 -uix"
    Then the command should succeed
    And the output should contain "Note: tag-0001 does not have tag 'uix'"
    And ticket "tag-0001" should have field "tags" with value "[ui]"

  Scenario Outline: Tag refuses an invalid tag and changes nothing
    Given a ticket exists with ID "tag-0001" and title "Tagged"
    And ticket "tag-0001" has field "tags" with value "[ui]"
    When I run "tikket tag tag-0001 backend <tag>"
    Then the command should fail
    And the output should contain "Error: invalid tag"
    And ticket "tag-0001" should have field "tags" with value "[ui]"

    Examples:
      | tag      |
      | a,b      |
      | --ui     |
      | '[ui]'   |
      | 'a b'    |

  Scenario: Tag without a tag shows usage
    Given a ticket exists with ID "tag-0001" and title "Tagged"
    When I run "tikket tag tag-0001"
    Then the command should fail
    And the output should contain "Usage:"

  Scenario: Repeated tag filters list tickets that have all of the tags
    Given a ticket exists with ID "tag-0001" and title "Both"
    And a ticket exists with ID "tag-0002" and title "Only ui"
    And a ticket exists with ID "tag-0003" and title "Only backend"
    And ticket "tag-0001" has field "tags" with value "[ui, backend]"
    And ticket "tag-0002" has field "tags" with value "[ui]"
    And ticket "tag-0003" has field "tags" with value "[backend]"
    When I run "tikket ls --tag=ui -T backend"
    Then the command should succeed
    And the output should contain "tag-0001"
    And the output should not contain "tag-0002"
    And the output should not contain "tag-0003"

  Scenario Outline: Not-tag filter leaves out tickets with the tag
    Given a ticket exists with ID "tag-0001" and title "UI work"
    And a ticket exists with ID "tag-0002" and title "UI and backend"
    And a ticket exists with ID "tag-0003" and title "Untagged"
    And ticket "tag-0001" has field "tags" with value "[ui]"
    And ticket "tag-0002" has field "tags" with value "[ui, backend]"
    When I run "tikket <command> <filters>"
    Then the command should succeed
    And the output should contain "tag-0001"
    And the output should not contain "tag-0002"
    And the output should not contain "tag-0003"

    Examples:
      | command | filters                    |
      | ls      | -T ui --not-tag=backend    |
      | ready   | --not-tag=backend --tag=ui |

  Scenario: Not-tag filter applies to blocked and closed
    Given a ticket exists with ID "block-001" and title "Blocked ui"
    And a ticket exists with ID "block-002" and title "Blocked wip"
    And a ticket exists with ID "block-003" and title "Blocker"
    And a ticket exists with ID "done-0001" and title "Done ui"
    And a ticket exists with ID "done-0002" and title "Done wip"
    And ticket "block-001" depends on "block-003"
    And ticket "block-002" depends on "block-003"
    And ticket "block-002" has field "tags" with value "[wip]"
    And ticket "done-0002" has field "tags" with value "[wip]"
    And ticket "done-0001" has status "closed"
    And ticket "done-0002" has status "closed"
    When I run "tikket blocked --not-tag=wip"
    Then the output should contain "block-001"
    And the output should not contain "block-002"
    When I run "tikket closed --not-tag=wip"
    Then the output should contain "done-0001"
    And the output should not contain "done-0002"

  Scenario Outline: Standalone filter leaves out epics and their work
    Given a ticket exists with ID "ep-epic" and title "Epic" with priority 1
    And ticket "ep-epic" has field "type" with value "epic"
    And a ticket exists with ID "ep-child" and title "Child" with parent "ep-epic"
    And a ticket exists with ID "ep-dep" and title "Epic dependency"
    And a ticket exists with ID "ep-loose" and title "Loose"
    And ticket "ep-epic" depends on "ep-dep"
    When I run "tikket <command> --standalone"
    Then the command should succeed
    And the output should contain "ep-loose"
    And the output should not contain "ep-epic"
    And the output should not contain "ep-child"
    And the output should not contain "ep-dep"

    Examples:
      | command |
      | ls      |
      | ready   |

  Scenario: Standalone filter leaves out tickets with any parent
    Given a ticket exists with ID "ep-task" and title "Parent task"
    And a ticket exists with ID "ep-sub" and title "Subtask" with parent "ep-task"
    When I run "tikket ls --standalone"
    Then the output should contain "ep-task"
    And the output should not contain "ep-sub"

  Scenario: Tags lists each tag with open and closed counts
    Given a ticket exists with ID "tag-0001" and title "Open ui"
    And a ticket exists with ID "tag-0002" and title "Active ui"
    And a ticket exists with ID "tag-0003" and title "Closed ui"
    And a ticket exists with ID "tag-0004" and title "Untagged"
    And ticket "tag-0001" has field "tags" with value "[ui, backend]"
    And ticket "tag-0002" has field "tags" with value "[ui]"
    And ticket "tag-0003" has field "tags" with value "[ui]"
    And ticket "tag-0002" has status "in_progress"
    And ticket "tag-0003" has status "closed"
    When I run "tikket tags"
    Then the command should succeed
    And the output line count should be 2
    And the output line 1 should match pattern "^backend\s+1 open\s+0 closed$"
    And the output line 2 should match pattern "^ui\s+2 open\s+1 closed$"

  Scenario: Tags prints nothing on an empty tickets directory
    When I run "tikket tags"
    Then the command should succeed
    And the output should be empty

  Scenario: Check reports tags missing from the known tags file
    Given a file exists at ".tickets/.tags" containing "ui backend  # areas"
    And a ticket exists with ID "tag-0001" and title "Known"
    And a ticket exists with ID "tag-0002" and title "Misspelt"
    And ticket "tag-0001" has field "tags" with value "[ui, backend]"
    And ticket "tag-0002" has field "tags" with value "[ui, bakend]"
    When I run "tikket check"
    Then the command should fail
    And the output should contain "tag-0002: tag bakend is not in .tags"
    And the output should contain "1 problem(s) found"

  Scenario: Check ignores tags when there is no known tags file
    Given a ticket exists with ID "tag-0001" and title "Tagged"
    And ticket "tag-0001" has field "tags" with value "[anything]"
    When I run "tikket check"
    Then the command should succeed

  Scenario Outline: Writing a tag missing from the known tags file warns
    Given a file exists at ".tickets/.tags" containing "ui"
    And a ticket exists with ID "tag-0001" and title "Tagged"
    When I run "tikket <command>"
    Then the command should succeed
    And the output should contain "Warning: tag 'bakend' is not in"
    And the output should not contain "Warning: tag 'ui'"

    Examples:
      | command                              |
      | tag tag-0001 ui bakend               |
      | set tag-0001 tags ui,bakend          |
      | create New --tags ui,bakend          |
