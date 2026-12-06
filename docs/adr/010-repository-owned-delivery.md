# 010 Repository-owned delivery

Status: accepted
Date: 2026-12-06

Bridge uses a repository-owned build and test command, issue-linked pull requests, and maintainer approval. Its Backlog.md board records actionable work and points to product scope and evidence. The subgroup home coordinates work across repositories and provides the review workflow.

The previous setup vendored AgentFlow and carried Meshloop configuration. Keeping those tools would retain a second delivery workflow, generated agent adapters, and a Node dependency tree for workflow scripts. Removing them keeps the Rust build and release checks available directly and leaves product contracts, evidence, and release workflows in place.
