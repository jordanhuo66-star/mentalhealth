import torch
import nltk
from transformers import pipeline
from nltk.tokenize import sent_tokenize
import numpy as np

try:
    nltk.data.find('tokenizers/punkt')
    nltk.data.find('tokenizers/punkt_tab')
    nltk.data.find('sentiment/vader_lexicon.zip')
except LookupError:
    nltk.download('punkt')
    nltk.download('punkt_tab')
    nltk.download('vader_lexicon')

from nltk.sentiment.vader import SentimentIntensityAnalyzer

class EmotionClassifier:
    def __init__(self):
        self.model_name = "mehmet0sahinn/distilbert-emotion"
        self.device = 0 if torch.cuda.is_available() else -1
        
        print(f"Initializing Emotion Model: {self.model_name} (Device: {self.device})...")
        self.classifier = pipeline("text-classification", model=self.model_name, top_k=None, device=self.device)
        self.custom_labels = ["sadness", "joy", "love", "anger", "fear", "surprise"]
        self.label_mapping = {"LABEL_0": "sadness", "LABEL_1": "joy", "LABEL_2": "love", "LABEL_3": "anger", "LABEL_4": "fear", "LABEL_5": "surprise"}
        self.sentiment_analyzer = SentimentIntensityAnalyzer()
        
        print(f"Loading RoBERTa sentiment model... (Device: {self.device})")
        self.roberta_sentiment = pipeline("sentiment-analysis", model="cardiffnlp/twitter-roberta-base-sentiment-latest", top_k=None, device=self.device)
        
        self.imagery_roles = {
            "NATURE_PASSIVE": {'river', 'rain', 'quiet', 'sunset', 'colors', 'sky', 'dusk', 'gentle', 'soft', 'mist', 'haze', 'sun', 'window', 'afternoon', 'low', 'slanted', 'light', 'evening', 'meadow'},
            "NATURE_FORCE": {'storm', 'flood', 'fire', 'thunder', 'lightning', 'relentless', 'wreckage', 'shatter', 'crush'},
            "HUMAN_STILLNESS": {'wait', 'breathe', 'stand', 'ritual', 'folds', 'invisible', 'hollow', 'still', 'pause', 'breath', 'pocket', 'listened', 'earbuds'},
            "SOCIAL_WARMTH": {'friend', 'wine', 'snacks', 'laughed', 'together', 'comfort', 'warmth', 'sat', 'embrace', 'share', 'conversation', 'humming', 'barista'},
            "PROACTIVE_HOPE": {'start', 'plant', 'bloom', 'cleanse', 'resolve', 'future', 'healing', 'climb', 'reach'},
            "NOSTALGIC_RECALL": {'old', 'college', 'dorm', 'song', 'memory', 'years', 'back', 'past', 'once'},
            "ABSTRACT_UNCERTAINTY": {'odd', 'funny', 'ritual', 'invisible', 'things', 'folds', 'somehow', 'perhaps', 'sometimes', 'maybe'}
        }
        
        self.abstract_terms = {'things', 'invisible', 'time', 'life', 'folds', 'odd', 'ritual', 'somewhere', 'beyond', 'essence', 'merely', 'sometimes'}
        self.third_person = {'he', 'his', 'him', 'she', 'her', 'hers', 'they', 'them', 'their'}
        self.feeling_verbs = {'felt', 'thought', 'seemed', 'wondered', 'looking', 'seeming', 'listened'}

        print("[OK] EmotionClassifier V3.3 (Dimension Unbound) Initialized")

    def _calculate_polarity_batch(self, texts):
        vader_compounds = [self.sentiment_analyzer.polarity_scores(t)['compound'] for t in texts]
        roberta_results = self.roberta_sentiment([t[:512] for t in texts])
        final_pols = []
        for v, r_res in zip(vader_compounds, roberta_results):
            r = 0.0
            for item in r_res:
                l, s = item['label'].lower(), item['score']
                if l == 'positive': r += s
                elif l == 'negative': r -= s
            final_pols.append(0.3 * v + 0.7 * r)
        return final_pols

    def _softmax(self, logits):
        logits_arr = np.clip(np.array([logits[l] for l in self.custom_labels]), -10, 10)
        exp_vals = np.exp(logits_arr - np.max(logits_arr))
        probs = exp_vals / exp_vals.sum()
        return {l: float(p) for l, p in zip(self.custom_labels, probs)}

    def _calculate_entropy(self, dist):
        return -sum(p * np.log(p + 1e-9) for p in dist.values()) / np.log(len(self.custom_labels))

    def _apply_polarity_rules(self, polarity, base_logits):
        effects = {l: 0.0 for l in self.custom_labels}
        effects['joy'] += polarity * 6.0; effects['love'] += polarity * 5.0
        effects['sadness'] -= polarity * 5.0; effects['anger'] -= polarity * 6.0; effects['fear'] -= polarity * 4.0
        if polarity < -0.3:
            for pos_e in ['joy', 'love']:
                if base_logits[pos_e] > 1.2: effects[pos_e] -= (abs(polarity) * 12.0)
        elif polarity > 0.2:
            for neg_e in ['sadness', 'anger', 'fear']:
                if base_logits[neg_e] > 1.2: effects[neg_e] -= (polarity * 12.0)
        return effects

    def _apply_imagery_rules(self, words, polarity):
        effects = {l: 0.0 for l in self.custom_labels}
        if words & self.imagery_roles['NOSTALGIC_RECALL']:
            effects['joy'] += 2.0; effects['love'] += 1.5; effects['anger'] -= 5.0; effects['sadness'] += 0.5
        if words & self.imagery_roles['ABSTRACT_UNCERTAINTY']:
            effects['fear'] -= 8.0; effects['surprise'] += 3.0; effects['sadness'] += 0.5
        if words & self.imagery_roles['NATURE_PASSIVE']:
            # Passive nature contributes more to MELANCHOLY/PEACE than raw sadness
            effects['sadness'] += 0.3; effects['joy'] += 0.4; effects['anger'] -= 5.0; effects['fear'] -= 4.0
        if words & self.imagery_roles['HUMAN_STILLNESS']:
            effects['fear'] -= 4.0; effects['anger'] -= 4.0; effects['sadness'] += 0.2
        if words & self.imagery_roles['NATURE_FORCE']:
            effects['fear'] += 2.0; effects['surprise'] += 1.5
        if words & self.imagery_roles['SOCIAL_WARMTH']:
            effects['love'] += 2.0; effects['joy'] += 1.5; effects['anger'] -= 3.0
        return effects

    def _apply_perspective_rules(self, words, polarity):
        effects = {l: 0.0 for l in self.custom_labels}
        if words & self.third_person and polarity < 0.2 and not (words & self.feeling_verbs):
            effects['joy'] -= 1.5; effects['love'] -= 1.5
        return effects

    def predict(self, text):
        sentences = sent_tokenize(text)
        if not sentences: return {"dominant_emotion": [], "global_distribution": {}}
        polarities = self._calculate_polarity_batch(sentences)
        model_outputs_batch = self.classifier(sentences)
        results = []
        total_weight = 0.0; weighted_global_dist = {label: 0.0 for label in self.custom_labels}
        weighted_val = 0.0; weighted_aro = 0.0
        last_chunk_start = int(len(sentences) * 0.75); window_dists = []

        for idx, (sent, polarity, model_outputs) in enumerate(zip(sentences, polarities, model_outputs_batch)):
            words = set(sent.lower().replace('.', '').replace(',', '').replace('!', '').replace('?', '').split())
            base_logits = {label: 0.0 for label in self.custom_labels}
            for item in model_outputs:
                target = self.label_mapping.get(item['label'])
                if target: base_logits[target] = np.log(max(0.001, min(0.999, item['score'])) / (1.0 - max(0.001, min(0.999, item['score']))))

            p_e = self._apply_polarity_rules(polarity, base_logits)
            i_e = self._apply_imagery_rules(words, polarity)
            ps_e = self._apply_perspective_rules(words, polarity)
            
            # --- POSITIVE REFRAME RULE (User logic) ---
            if words & self.abstract_terms and polarity > -0.25:
                # Philosophical/Reflection mitigation
                p_e['sadness'] -= 2.0
                p_e['joy'] += 1.0

            final_logits = {l: base_logits[l] + p_e[l] + i_e[l] + ps_e[l] for l in self.custom_labels}
            current_dist = self._softmax(final_logits)
            entropy = self._calculate_entropy(current_dist)
            
            # Arousal: Energy level
            raw_arousal = max(current_dist['fear'], current_dist['anger'], current_dist['surprise'])
            arousal_mod = 0.0
            if words & (self.imagery_roles['NATURE_PASSIVE'] | self.imagery_roles['HUMAN_STILLNESS']): 
                arousal_mod -= 0.6 # Stronger dampening
            if words & self.imagery_roles['NATURE_FORCE']: arousal_mod += 0.5
            arousal = max(0.0, min(1.0, raw_arousal + arousal_mod))

            weight = float(len(sent))
            if idx == 0: weight *= 1.2
            if idx == len(sentences) - 1 and not (words & self.abstract_terms): weight *= 1.8
            if words & self.abstract_terms: weight *= 0.3
            
            total_weight += weight
            for l, s in current_dist.items(): weighted_global_dist[l] += s * weight
            weighted_val += polarity * weight; weighted_aro += arousal * weight
            results.append({"sentence": sent, "distribution": current_dist, "valence": round(polarity, 3), "arousal": round(arousal, 3), "entropy": round(entropy, 3), "weight": weight, "top_emotion": max(current_dist, key=current_dist.get)})
            if idx >= last_chunk_start: window_dists.append(current_dist)

        global_dist = {k: v / total_weight for k, v in weighted_global_dist.items()}
        if window_dists:
            win_avg = {l: sum(d[l] for d in window_dists) / len(window_dists) for l in self.custom_labels}
            if self._calculate_entropy(win_avg) < 0.7:
                for l in self.custom_labels: global_dist[l] = (global_dist[l] * 0.4) + (win_avg[l] * 0.6)

        norm_global = {k: v / sum(global_dist.values()) for k, v in global_dist.items()}
        avg_v = weighted_val / total_weight
        avg_a = weighted_aro / total_weight
        g_ent = self._calculate_entropy(norm_global)
        
        # --- NEW TRAJECTORY LOGIC (avg_a and avg_v aware) ---
        traj = self._calculate_trajectory(results, avg_a, avg_v)
        
        doms = []
        if g_ent > 0.8: doms.append("UNCERTAINTY")
        v_j, v_s, v_l = norm_global['joy'], norm_global['sadness'], norm_global['love']
        
        # --- PEACE Logic ---
        is_calm = avg_a < 0.25 and avg_v > -0.1
        
        # Dominant filters
        top_b = max(norm_global, key=norm_global.get)
        
        final_doms = []
        
        # If the base emotion is extremely strong (e.g. > 0.4), it should definitely lead.
        if norm_global[top_b] > 0.4:
            final_doms.append(top_b)
            
        if is_calm and norm_global.get('joy', 0) < 0.4:
            final_doms.append("PEACE")
        
        if avg_v < 0.2 and avg_a < 0.5 and (v_s > 0.15 or v_j > 0.15): final_doms.append("MELANCHOLY")
        if v_j > 0.15 and v_s > 0.15: final_doms.append("BITTERSWEET")
        if "MELANCHOLY" in final_doms and v_l > 0.15: final_doms.append("NOSTALGIA")
        if avg_a < 0.3 and avg_v > 0.0 and "ASCENDING" in traj: final_doms.append("RELIEF")
        
        # If PEACE is strong, suppress accidental sadness from base indicators
        if "PEACE" in final_doms and top_b == "sadness" and norm_global[top_b] < 0.55:
            pass
        elif top_b not in final_doms and (g_ent < 0.75 or norm_global[top_b] > 0.25):
            final_doms.append(top_b)
            
        # Clean up
        if "PEACE" in final_doms and "sadness" in final_doms and avg_v >= 0:
            final_doms.remove("sadness")

        # Remove duplicates while preserving order
        unique_doms = []
        for d in final_doms:
            if d not in unique_doms:
                unique_doms.append(d)

        return {"sentences": results, "global_distribution": norm_global, "dominant_emotion": unique_doms, "avg_valence": round(avg_v, 3), "avg_arousal": round(avg_a, 3), "avg_entropy": round(g_ent, 3), "trajectory": traj, "pivots": self._detect_pivots(results)}

    def _calculate_trajectory(self, results, avg_aro, avg_val):
        if len(results) < 2: return "STABLE"
        vals = [r['valence'] for r in results]
        trend = (vals[-1] - vals[0]) / (len(vals) - 1) if len(vals) < 4 else np.polyfit(range(len(vals)), vals, 1)[0]
        
        # Settlement Check (User Idea)
        if trend < -0.1 and avg_aro < 0.25 and avg_val > -0.1:
            return "SETTLING"
            
        arc = "ASCENDING" if trend > 0.1 else "DESCENDING" if trend < -0.1 else "FLAT"
        if vals[-1] - vals[0] > 0.5: arc += " -> RESOLUTION"
        elif vals[-1] - vals[0] < -0.5: arc += " -> DOWNWARD SPIRAL"
        return arc

    def _detect_pivots(self, results):
        pivots = []
        for i in range(1, len(results)):
            d1, d2 = results[i-1]['distribution'], results[i]['distribution']
            if sum(d1[l] * np.log((d1[l] + 1e-9) / (d2[l] + 1e-9)) for l in self.custom_labels) > 0.6: pivots.append(i)
        return pivots

if __name__ == "__main__":
    res = EmotionClassifier().predict("The café was quiet. Everything felt still.")
    print(f"Dominant: {res['dominant_emotion']}")
