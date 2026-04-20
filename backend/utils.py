def check_sensitive(message: str) -> bool:
    """
    检查消息中是否包含需要紧急干预或报警的敏感词汇。
    通常包括自残、自杀或极度心理困扰的表达。
    """
    sensitive_keywords = [
        # English
        "suicide", "kill myself", "want to die", "end my life", "i'm done with life",
        "no reason to live", "better off dead", "cutting myself", "self harm",
        
        # Chinese
        "自杀", "想死", "活不下去", "结束生命", "不想活了", "割腕", "跳楼",
        "不想在世界上", "生不如死", "活得很累不想活", "想离开这个世界",
        "自殺", "結束生命"
    ]
    
    msg_lower = message.lower()
    for keyword in sensitive_keywords:
        if keyword in msg_lower:
            return True
            
    return False
