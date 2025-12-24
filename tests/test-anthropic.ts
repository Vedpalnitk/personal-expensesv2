import Anthropic from '@anthropic-ai/sdk';
import * as dotenv from 'dotenv';
import * as path from 'path';

dotenv.config({ path: path.resolve(__dirname, '../.env') });

const client = new Anthropic({
  apiKey: process.env.AI_API_KEY
});

const models = [
  'claude-haiku-4-5',
  'claude-haiku-4-5-20251001'
];

async function testModel(model: string) {
  console.log(`\nTesting: ${model}`);
  try {
    const response = await client.messages.create({
      model: model,
      max_tokens: 50,
      messages: [{ role: 'user', content: 'Say "Hello" in one word.' }]
    });
    console.log(`SUCCESS - ${model}`);
    const textContent = response.content[0] as { type: string; text: string };
    console.log(`Response: ${textContent.text}`);
  } catch (error: unknown) {
    console.log(`FAILED - ${model}`);
    const err = error as Error;
    console.log(`Error: ${err.message}`);
  }
}

async function main() {
  console.log('Testing Anthropic Models...');
  for (const model of models) {
    await testModel(model);
  }
}

main();
