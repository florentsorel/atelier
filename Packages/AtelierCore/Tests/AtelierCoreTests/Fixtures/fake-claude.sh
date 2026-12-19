#!/bin/sh
# Stands in for Claude Code in tests. It reads the lines the session writes and
# answers with lines shaped like those of `claude --print --output-format stream-json`.

emit() {
    printf '%s\n' "$1"
}

emit '{"type":"system","subtype":"init","session_id":"fake-session","model":"fake-model","cwd":"/tmp","permissionMode":"default"}'

while IFS= read -r line; do
    case "$line" in
        *'"subtype":"initialize"'*)
            emit '{"type":"control_response","response":{"subtype":"success","request_id":"init"}}'
            ;;
        *'"type":"user"'*)
            emit '{"type":"assistant","message":{"content":[{"type":"tool_use","id":"tool-1","name":"Bash","input":{"command":"echo hello"}}]}}'
            emit '{"type":"control_request","request_id":"permission-1","request":{"subtype":"can_use_tool","tool_name":"Bash","input":{"command":"echo hello"}}}'
            ;;
        *'"behavior":"allow"'*)
            emit '{"type":"user","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"tool-1","content":"hello","is_error":false}]}}'
            emit '{"type":"assistant","message":{"content":[{"type":"text","text":"Done."}]}}'
            emit '{"type":"system","subtype":"post_turn_summary","status_category":"review_ready","status_detail":"Done.","needs_action":""}'
            emit '{"type":"result","subtype":"success","result":"Done.","stop_reason":"end_turn"}'
            ;;
    esac
done

echo "fake claude: input closed" >&2
