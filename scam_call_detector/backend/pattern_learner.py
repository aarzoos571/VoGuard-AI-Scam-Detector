import sqlite3
from collections import Counter
import re

DB_FILE = "scam_calls.db"

def extract_phrases():

    conn = sqlite3.connect(DB_FILE)
    cursor = conn.cursor()

    cursor.execute("SELECT transcript FROM scam_calls")
    rows = cursor.fetchall()

    conn.close()

    phrases = []

    for row in rows:

        text = row[0].lower()

        words = re.findall(r'\b[a-z]{4,}\b', text)

        for i in range(len(words) - 1):

            phrase = words[i] + " " + words[i+1]

            phrases.append(phrase)

    counts = Counter(phrases)

    learned = []

    for phrase, count in counts.items():

        if count >= 2:
            learned.append(phrase)

    return learned