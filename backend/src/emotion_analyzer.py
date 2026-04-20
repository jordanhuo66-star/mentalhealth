from emotion_classifier import EmotionClassifier

class EmotionAnalyzer:
    """
    Refined Emotion Analyzer that wraps the advanced EmotionClassifier.
    Maintains the older interface for backward compatibility while
    providing the benefits of the new logit-based rule engine.
    """
    
    def __init__(self):
        self.classifier = EmotionClassifier()
        self.emotions = self.classifier.custom_labels

    def analyze(self, text):
        """
        Wraps EmotionClassifier.predict() to match the legacy analyze() interface.
        """
        res = self.classifier.predict(text)
        
        # Format sentences to match legacy 'top_3' interface
        sent_results = []
        for s in res['sentences']:
            sorted_e = sorted(s['distribution'].items(), key=lambda x: x[1], reverse=True)
            sent_results.append({
                "text": s['sentence'],
                "polarity": s['valence'],
                "top_3": sorted_e[:3]
            })
            
        return {
            "sentences": sent_results,
            "global_distribution": res['global_distribution'],
            "dominant_emotion": res['dominant_emotion'][0] if res['dominant_emotion'] else "unknown",
            "virtual_labels": res['dominant_emotion'],
            "trajectory": res.get('trajectory', 'FLAT'),
            "is_mixed_affect": res.get('is_mixed_affect', False)
        }

if __name__ == "__main__":
    analyzer = EmotionAnalyzer()
    
    test_cases = [
        ("Cafe Scene", "The café was out of my usual order, so I tried something called 'Lavender Fog.' It tasted like a meadow in a cup. Sometimes, the wrong order gives you the right afternoon."),
        ("Reflective", "Woke up determined to finish the book. Instead, I spent two hours watching a squirrel on the balcony. A gentle day."),
        ("Negation", "I am not happy about this! But it is a good lesson."),
        ("Strong Paradox", "He proposed to me. But I discovered the ring was fake. The whole relationship was a lie.")
    ]

    for name, text in test_cases:
        print(f"\n" + "="*70)
        print(f"TEST: {name}")
        print("-" * 70)
        res = analyzer.analyze(text)
        
        print(f"Global Result: {res['dominant_emotion'].upper()}")
        print(f"Virtual Labels: {res['virtual_labels']}")
        print(f"Trajectory: {res['trajectory']}")
        
        print("\nSentence Analysis:")
        for i, s in enumerate(res['sentences'], 1):
            print(f"  {i}. [P:{s['polarity']:+.2f}] {s['top_3'][0][0]} ({s['top_3'][0][1]:.2f}) | {s['text'][:60]}...")
    
    print("\n" + "="*70)
    print("✅ TEST SUITE COMPLETED (LEVERAGING EMOTIONCLASSIFIER)")
    print("="*70)
