import os
import uuid
import logging
import time

import whisper
from fastapi import FastAPI, UploadFile
from fastapi.middleware.cors import CORSMiddleware

from scam_db import save_call
from pattern_learner import extract_phrases


# ----------------------------
# basic setup
# ----------------------------

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Better Hindi accuracy with moderate latency on CPU devices.
model = whisper.load_model("base")

os.makedirs("logs", exist_ok=True)

LOG_FILE = "logs/transcripts.txt"
KEYWORD_FILE = "logs/learned_keywords.txt"


# ----------------------------
# scam keyword database
# ----------------------------

SCAM_PATTERNS = {

    "authority":[
        "bank","rbi","income tax","police",
        "cyber crime","customs","government",
        "support team","card department",

        # Hindi
        "बैंक","सरकार","पुलिस","कस्टमर केयर"
    ],

    "urgency":[
        "urgent","immediately","today",
        "right now","last warning",
        "account blocked","account suspended",

        # Hindi
        "तुरंत","अभी","खाता ब्लॉक","खाता बंद"
    ],

    "credential_request":[
        "otp","o t p","one time password",
        "pin","password","verification code",
        "card number","cvv",

        # Hindi
        "ओटीपी","पासवर्ड","वेरिफिकेशन कोड"
    ],

    "money_request":[
        "transfer","transfer money","send money",
        "upi","payment","processing fee",
        "service charge",

        # Hindi
        "पैसे भेजो","यूपीआई","पेमेंट","ट्रांसफर"
    ]
}


# ----------------------------
# load learned keywords
# ----------------------------

def load_learned_keywords():

    if not os.path.exists(KEYWORD_FILE):
        return []

    with open(KEYWORD_FILE,"r",encoding="utf-8") as f:
        words=list(set([x.strip() for x in f.readlines()]))

    return words


# ----------------------------
# learn new keywords
# ----------------------------

def learn_keywords(text):

    words=text.lower().split()

    with open(KEYWORD_FILE,"a",encoding="utf-8") as f:

        for w in words:

            if len(w)>4 and not w.isdigit():
                f.write(w+"\n")


# ----------------------------
# detect scam stages
# ----------------------------

def detect_stages(text):

    text=text.lower()

    stages=[]

    for stage,words in SCAM_PATTERNS.items():

        for w in words:

            if w in text:
                stages.append(stage)
                break

    learned=load_learned_keywords()

    for w in learned:

        if w in text:
            stages.append("learned_pattern")
            break

    return list(set(stages))


# ----------------------------
# risk calculation
# ----------------------------

def calculate_risk(stages):

    score=0

    if "authority" in stages:
        score+=0.4

    if "urgency" in stages:
        score+=0.4

    if "credential_request" in stages:
        score+=0.7

    if "money_request" in stages:
        score+=0.7

    if "learned_pattern" in stages:
        score+=0.2

    return min(score,1)


def classify(score):

    if score<0.3:
        return "SAFE"

    if score<0.6:
        return "SUSPICIOUS"

    return "SCAM"


# ----------------------------
# health check
# ----------------------------

@app.get("/health")
def health():

    return {"status":"ok"}


# ----------------------------
# analyze audio
# ----------------------------

@app.post("/analyze")
async def analyze(audio:UploadFile):

    start=time.time()

    file=f"temp_{uuid.uuid4()}.wav"

    try:

        with open(file,"wb") as f:
            f.write(await audio.read())

        # Single-pass transcription keeps latency low enough for app feedback.
        hi_result=model.transcribe(
            file,
            language="hi",
            task="transcribe",
            temperature=0,
            best_of=1,
            beam_size=1,
            fp16=False
        )

        hindi_transcript=hi_result["text"]

        # Skip translation in the hot path. Preserve the field for app compatibility.
        english_transcript=""

        print("HINDI:",hindi_transcript)
        print("ENGLISH:",english_transcript)

        stages=detect_stages(hindi_transcript)

        risk_score=calculate_risk(stages)

        risk_level=classify(risk_score)

        save_call(hindi_transcript,risk_score,stages)

        # Keep the request path responsive. Background learning can be re-added later.

        latency=time.time()-start

        with open(LOG_FILE,"a",encoding="utf-8") as f:
            f.write(f"{risk_score} | {hindi_transcript}\n")

        return {

            # transcripts
            "hindi_transcript": hindi_transcript,
            "english_transcript": english_transcript,

            # scam results
            "risk_score": risk_score,
            "risk_level": risk_level,

            # patterns for interface
            "detected_patterns": stages,

            # performance
            "processing_time": latency
        }

    finally:

        if os.path.exists(file):
            os.remove(file)
