
import re
import time
import string
from collections import defaultdict
from graph_engine import EscalationGraph

from sentence_transformers import SentenceTransformer
from sklearn.metrics.pairwise import cosine_similarity


# ----------------------------
# Scam Stage Definitions
# ----------------------------

stages = {

"authority":[
"bank officer",
"bank verification",
"customer care",
"bank se bol raha hu"
],

"urgency":[
"account will be blocked",
"account blocked",
"immediate action required",
"account freeze ho jayega"
],

"credential":[
"verification code",
"otp",
"otp boliye",
"otp bataiye",
"verification ke liye otp",
"kyc verification"
],

"payment":[
"transfer money",
"gift card",
"upi transfer"
]

}


# ----------------------------
# Keyword List
# ----------------------------

scam_keywords = [
"otp",
"verification",
"transfer",
"gift",
"kyc",

# Hindi
"ओटीपी",
"केवाईसी",
"पैसे"
]


# ----------------------------
# Semantic Scam Pattern Database
# ----------------------------

scam_scripts = [

# English scam scripts
"share your otp to verify account",
"confirm your verification code",
"your bank account will be blocked",
"confirm security code sent to your phone",
"pay customs fee to release parcel",
"update kyc immediately",
"your account has suspicious activity",
"provide otp for verification",
"transfer money to secure account",

# Hindi scam scripts
"अपना ओटीपी बताइए",
"आपका बैंक खाता ब्लॉक हो जाएगा",
"केवाईसी अपडेट करें",
"ओटीपी बताइए वेरिफिकेशन के लिए",
"आपका पार्सल कस्टम में अटका है",
"तुरंत पैसे भेजिए",
"आपका खाता बंद हो सकता है"

]

# ----------------------------
# Load Semantic AI Model
# ----------------------------

model = SentenceTransformer("paraphrase-multilingual-MiniLM-L12-v2")
scam_embeddings = model.encode(scam_scripts)


# ----------------------------
# Semantic Similarity Detection
# ----------------------------

def semantic_scam_score(text):

    text_embedding = model.encode([text])

    similarity = cosine_similarity(
        text_embedding,
        scam_embeddings
    )

    return float(similarity.max())


# ----------------------------
# Stage Detection
# ----------------------------

def detect_stages(text):

    text = text.lower()
    detected = []

    for stage, words in stages.items():

        words_sorted = sorted(words, key=len, reverse=True)

        for word in words_sorted:

            pattern = r"\b" + re.escape(word) + r"\b"

            if re.search(pattern, text):
                detected.append(stage)
                break

    if "account" in text and "blocked" in text:
        detected.append("urgency")

    seen=set()
    ordered=[]

    for s in detected:
        if s not in seen:
            ordered.append(s)
            seen.add(s)

    return ordered


# ----------------------------
# Keyword Density Detection
# ----------------------------

def keyword_density(text):

    words=text.lower().split()

    cleaned=[w.strip(string.punctuation) for w in words]

    if len(cleaned)==0:
        return 0

    count=sum(1 for w in cleaned if w in scam_keywords)

    return min(count/(len(cleaned)+5),1)


# ----------------------------
# Main Scam Detector Class
# ----------------------------

class ScamDetector:

    def __init__(self):

        self.graph=EscalationGraph()
        self.last_stage=None
        self.last_stage_time=0
        self.transcript_buffer=""
        self.stage_frequency=defaultdict(int)

    def process_text(self,text):

        now=time.time()

        self.transcript_buffer+=" "+text
        self.transcript_buffer=self.transcript_buffer[-1000:]

        detected=detect_stages(text)

        valid=[]

        for stage in detected:

            if stage==self.last_stage and stage!="credential":
                if (now-self.last_stage_time)<5:
                    continue

            if self.last_stage:
                self.graph.add_transition(self.last_stage,stage)

            self.last_stage=stage
            self.last_stage_time=now

            self.stage_frequency[stage]+=1

            valid.append(stage)

        # Scores
        graph_score=self.graph.get_score()
        keyword_score=keyword_density(text)
        semantic_score=semantic_scam_score(text)

        repeat_boost=0

        if self.stage_frequency["credential"]>2:
            repeat_boost=0.2

        # Final Risk Score
        # Final Risk Score
        risk_score = (
        0.35 * graph_score +
        0.20 * keyword_score +
        0.35 * semantic_score +
        repeat_boost
        )

        risk_score=min(risk_score,1)

        return (
            risk_score,
            graph_score,
            keyword_score,
            semantic_score,
            valid,
            repeat_boost,
            self.graph.export_transitions(),
            self.graph.export_nodes()
        )

