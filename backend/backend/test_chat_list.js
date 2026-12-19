const axios = require('axios');
const baseURL = 'http://localhost:3000';
const secretKey = 'webintez_kklive_secret_key_2026';

async function testChatList() {
    try {
        const resp = await axios.get(`${baseURL}/chatTopic/chatList?userId=69ac128e897cb10e48a7ac86`, {
            headers: { key: secretKey }
        });
        console.log('Chat List Response:', JSON.stringify(resp.data, null, 2));
    } catch (error) {
        console.log('Error testing chat list:', error.message);
        if (error.response) console.log('Response data:', error.response.data);
    }
}

testChatList();
