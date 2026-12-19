const axios = require("axios");

async function run() {
    try {
        // 1. Login
        const loginRes = await axios.post("http://127.0.0.1:3000/admin/login", {
            email: "admin@alivedream.in",
            password: "ChangeThisPassword123"
        });
        
        const token = loginRes.data.token;
        console.log("Logged in. Token:", token ? "Yes" : "No");

        // 2. Fetch App Admins
        const getAdmins = await axios.get("http://127.0.0.1:3000/admin/getAppAdmins", {
            headers: { key: token }
        });
        
        console.log("App Admins Response:", getAdmins.data);
    } catch (e) {
        console.error(e.response ? e.response.data : e.message);
    }
}

run();
