# VoGuard – AI Scam Call Detection System

## Overview
VoGuard is an AI-based system designed to detect scam calls using real-time speech processing and natural language processing (NLP).
Unlike traditional systems that rely on phone number databases, VoGuard analyzes the actual conversation to identify scam patterns.

## Key Features
- Real-time speech-to-text transcription using Whisper
- NLP-based scam detection from conversation content
- Hybrid risk scoring model (0–1)
- Explainable outputs (risk level, triggers, transcript)
- Backend-driven processing with mobile integration

## Architecture
Audio Input → Speech-to-Text (Whisper) → NLP Processing → Risk Scoring → Result Output

## Tech Stack
- Backend: FastAPI
- Frontend: Flutter
- AI/NLP: Whisper
- Language: Python
- Tools: Git, GitHub

## Project Structure
VoGuard/  \n
├── backend/                # FastAPI backend server
├── frontend_app/          # Flutter mobile application
├── README.md

## How to Run the Project

### 1. Start Backend Server
Open terminal and navigate to backend folder:
cd backend

Install dependencies:
pip install fastapi uvicorn whisper

Run the server:
uvicorn server:app --host 0.0.0.0 --port 8000

Server will run at:
http://127.0.0.1:8000

### 2. Run Flutter App
Open terminal and navigate to frontend folder:
cd frontend_app

Install dependencies:
flutter pub get

Run the app:
flutter run

### 3. Connect App to Backend
In Flutter code, update API URL:
http://YOUR_IP:8000/analyze

Replace YOUR_IP with your system IP.

Example:
http://192.168.1.5:8000/analyze

## How It Works
- App detects incoming or unknown calls
- User records the conversation manually
- Audio is processed after the call ends
- Speech is converted to text using Whisper
- NLP analyzes conversation patterns
- System outputs:
  - Risk Level
  - Transcript
  - Scam indicators

## Limitations
- Android does not allow automatic call recording
- Recording must be manually triggered
- Works best in speaker mode

## Demo
(Add your demo video or screenshots here)

## Future Improvements
- Real-time detection during ongoing calls
- Improved accuracy using larger datasets
- Enhanced UI and alert system
- Integration with call logs and analytics
