#!/bin/bash
# Test the backend with a simple completion request

curl -X POST http://localhost:8000/complete \
  -H "Content-Type: application/json" \
  -d '{
    "Filename": "test.go",
    "Language": "go",
    "FileContent": "package main\n\nfunc add(a, b int) int {\n\treturn ",
    "CursorPosition": 48
  }'

echo ""
