# &#x20;      VoGuard – AI Scam Call Detection System



## How to Run the Project



#### **1. Start Backend Server**



***Open terminal and go to backend folder:***



cd backend



***Install dependencies:***



pip install fastapi uvicorn whisper



***Run the server:***



uvicorn server:app --host 0.0.0.0 --port 8000



Server will run at:

http://127.0.0.1:8000





#### 2\. Run Flutter App



***Open terminal in frontend\_app folder:***



cd frontend\_app



***Install packages:***



flutter pub get



***Run app:***



flutter run







#### **3. Connect App to Backend**



***In Flutter code, find this line:***



http://YOUR\_IP:8000/analyze



***Replace YOUR\_IP with your system IP***



Example:

http://192.168.1.5:8000/analyze





#### **4. How to Use**



\* App detects incoming/unknown calls

\* Shows warning notification

\* Tap mic button to record call

\* After call ends → audio is analyzed

\* Result shows:



&#x20; \* Risk Level

&#x20; \* Transcript

&#x20; \* Scam patterns



###### 

###### &#x20;***Important Notes***

###### 

###### ***\* Android does NOT allow automatic call recording***

###### ***\* Recording is user-controlled***

###### ***\* Works best in speaker mode***

