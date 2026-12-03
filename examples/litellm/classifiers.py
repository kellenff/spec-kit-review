# classifiers.py, next to the LiteLLM config
class AlwaysSimple:
    async def classify(self, context):
        return "SIMPLE"


always_simple = AlwaysSimple()
