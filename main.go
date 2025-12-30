package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"

	"github.com/joho/godotenv"
)

type ChatMessage struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

type ChatRequest struct {
	Model    string        `json:"model"`
	Messages []ChatMessage `json:"messages"`
}

type completionContext struct {
	Filename        string
	Language        string
	File_content    string
	Cursor_position int
}

type ChatCompletion struct {
	ID      string   `json:"id"`
	Model   string   `json:"model"`
	Choices []Choice `json:"choices"`
	// everything else is simply ignored
}

type Choice struct {
	Message Message `json:"message"`
}

type Message struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

func main() {
	posturl := "https://api.groq.com/openai/v1/chat/completions"
	err := godotenv.Load(".env")
	if err != nil {
		log.Fatal("Failed to load the env variables", err)
	}

	aiAPI := os.Getenv("GROQ_API_KEY")

	log.Print("Api key is", aiAPI)

	test := completionContext{
		Filename:        "main.go",
		Language:        "go",
		File_content:    "package main\n\nimport \"fmt\"\n\nfunc greet(name string) string {\n\treturn \n}\n\nfunc main() {\n\tfmt.Println(greet(\"world\"))\n}",
		Cursor_position: 78,
	}

	data := ChatRequest{
		Model: "llama-3.3-70b-versatile",
		Messages: []ChatMessage{
			{
				Role:    "user",
				Content: buildPrompt(test),
			},
		},
	}

	jsonData, err := json.Marshal(data)
	if err != nil {
		log.Fatal("Failed at formating data to json", err)
	}

	req, err := http.NewRequest("POST", posturl, bytes.NewReader(jsonData))
	if err != nil {
		log.Fatal("Failed at setting up the post request", err)
	}

	req.Header.Set("Content-Type", "application/json")
	Bearer := "Bearer " + aiAPI
	req.Header.Set("Authorization", Bearer)

	client := http.Client{}
	res, err := client.Do(req)
	if err != nil {
		log.Fatal("Failed at sending the post request", err)
	}

	resBody, err := io.ReadAll(res.Body)
	if err != nil {
		log.Fatal("impossible to read all res body", err)
	}

	var unmarshalledResponse ChatCompletion
	unmarshalError := json.Unmarshal(resBody, &unmarshalledResponse)

	if unmarshalError != nil {
		log.Fatal("Theres an error unmarshalling the response", unmarshalledResponse)
	}

	msg := unmarshalledResponse.Choices[0].Message.Content

	fmt.Println("msg", msg)
	defer res.Body.Close()
}

func buildPrompt(req completionContext) string {
	return fmt.Sprintf(`You are a code completion assistant. Complete the code at CURSOR POSITION 
	
Language: %s

%s<CURSOR>%s

Rules:
- Return ONLY the code that replaces <CURSOR>
- No markdown, no backticks, no explanation
- Match the existing style and indentation`,
		req.File_content,
		req.Cursor_position,
		// req.Suffix,
	)
}
