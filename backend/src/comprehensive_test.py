from emotion_classifier import EmotionClassifier
import json
import time

ec = EmotionClassifier()

print("=" * 70)
print("COMPREHENSIVE EMOTION CLASSIFICATION TEST (V3.1 - VERIFICATION)")
print("=" * 70)

def run_test(name, text):
    print(f"\n{name}")
    print("-" * 70)
    start_t = time.time()
    res = ec.predict(text)
    end_t = time.time()
    
    print(f"Time: {end_t - start_t:.3f}s | Dominant: {res['dominant_emotion']}")
    print(f"Global Entropy: {res['avg_entropy']} | Trajectory: {res['trajectory']}")
    print(f"Distribution: {json.dumps({k: round(v, 2) for k, v in res['global_distribution'].items() if v > 0.05}, indent=2)}")
    
    print("Sentence Analysis:")
    for i, s in enumerate(res['sentences']):
        print(f"  {i}: [{s['top_emotion'].upper()}] (V:{s['valence']:+.2f}, A:{s['arousal']:.2f}, E:{s['entropy']:.2f}) | {s['sentence'][:60]}...")

# Test 1: Paradoxical Scene (Lavender Fog)
run_test("Test 1: Paradoxical Scene", """I told them. My family. The silence that followed was the loudest sound I've ever heard. Then, my little sister squeezed my hand so tight it hurt. "We'll fight this," she said, simple as a fact. "Every step."

Now, looking at their determined faces in the soft lamplight, the fear hasn't vanished. But it's met its match. A new, ferocious feeling is rising—not hope, something harder. A vow. This isn't an ending. It's a battle line. And I am not alone.""")

# Test 3: Bittersweet (Invisible Things)
run_test("Test 3: Bittersweet & Uncertainty", "Today was... odd. I spent the whole morning waiting for an email that never came, refreshing my inbox like a ritual. Then, in the afternoon, I stumbled upon an old song—suddenly I was back in my college dorm, laughing with someone I haven't spoken to in years. Funny how time folds like that. Evening was quiet, just tea and the distant sound of rain. A day of invisible things.")

# Test 4: Sharp Pivot
run_test("Test 4: Sharp Pivot", "It was a beautiful morning, full of light and hope. Then the doorbell rang, and I received the worst news of my life. I couldn't breathe.")

print("\n" + "=" * 70)
print("VERIFICATION COMPLETED")
print("=" * 70)
