import Foundation

struct Provider {
    let id: String
    let name: String
    let endpoint: String   // full /v1/chat/completions URL (OpenAI-compatible)
    let model: String
}

enum Providers {
    static let list: [Provider] = [
        Provider(id:"deepseek-flash", name:"DeepSeek Flash", endpoint:"https://api.deepseek.com/v1/chat/completions", model:"deepseek-v4-flash"),
        Provider(id:"deepseek-pro", name:"DeepSeek Pro", endpoint:"https://api.deepseek.com/v1/chat/completions", model:"deepseek-v4-pro"),
        Provider(id:"openai-mini", name:"GPT-4o mini", endpoint:"https://api.openai.com/v1/chat/completions", model:"gpt-4o-mini"),
        Provider(id:"kimi", name:"Kimi (Moonshot)", endpoint:"https://api.moonshot.cn/v1/chat/completions", model:"moonshot-v1-8k"),
        Provider(id:"glm-flash", name:"GLM-4-Flash (智谱)", endpoint:"https://open.bigmodel.cn/api/paas/v4/chat/completions", model:"glm-4-flash"),
        Provider(id:"qwen-turbo", name:"Qwen Turbo (通义)", endpoint:"https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions", model:"qwen-turbo"),
    ]
    static func find(_ id:String)->Provider? { list.first{$0.id == id} }
}
