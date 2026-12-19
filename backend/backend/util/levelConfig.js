const levelThresholds = [
  { level: 1, threshold: 1000, title: "Rookie" },
  { level: 2, threshold: 1100, title: "Rookie" },
  { level: 3, threshold: 1200, title: "Rookie" },
  { level: 4, threshold: 1300, title: "Rookie" },
  { level: 5, threshold: 1400, title: "Rookie" },
  { level: 6, threshold: 1500, title: "Rookie" },
  { level: 7, threshold: 1600, title: "Rookie" },
  { level: 8, threshold: 1700, title: "Rookie" },
  { level: 9, threshold: 2000, title: "Rookie" },
  { level: 10, threshold: 2200, title: "Rookie" },
  { level: 11, threshold: 2500, title: "Rookie" },
  { level: 12, threshold: 2700, title: "Rookie" },
  { level: 13, threshold: 2900, title: "Rookie" },
  { level: 14, threshold: 3100, title: "Rookie" },
  { level: 15, threshold: 3300, title: "Rookie" },
  { level: 16, threshold: 3500, title: "Rookie" },
  { level: 17, threshold: 3700, title: "Rookie" },
  { level: 18, threshold: 3900, title: "Rookie" },
  { level: 19, threshold: 4400, title: "Rookie" },
  { level: 20, threshold: 5000, title: "Rookie" },
  { level: 21, threshold: 6000, title: "Rookie" },
  { level: 22, threshold: 7000, title: "Rookie" },
  { level: 23, threshold: 8000, title: "Rookie" },
  { level: 24, threshold: 9000, title: "Rookie" },
  { level: 25, threshold: 10000, title: "Rookie" },
  { level: 26, threshold: 12000, title: "Rookie" },
  { level: 27, threshold: 14000, title: "Rookie" },
  { level: 28, threshold: 16000, title: "Rookie" },
  { level: 29, threshold: 18000, title: "Rookie" },
  { level: 30, threshold: 20000, title: "Rookie" },
  { level: 31, threshold: 21000, title: "VIP" },
  { level: 32, threshold: 22000, title: "VIP" },
  { level: 33, threshold: 23000, title: "VIP" },
  { level: 34, threshold: 24000, title: "VIP" },
  { level: 35, threshold: 25000, title: "VIP" },
  { level: 36, threshold: 26000, title: "VIP" },
  { level: 37, threshold: 27000, title: "VIP" },
  { level: 38, threshold: 28000, title: "VIP" },
  { level: 39, threshold: 29000, title: "VIP" },
  { level: 40, threshold: 30000, title: "VIP" },
  { level: 41, threshold: 32000, title: "VIP" },
  { level: 42, threshold: 34000, title: "VIP" },
  { level: 43, threshold: 36000, title: "VIP" },
  { level: 44, threshold: 38000, title: "VIP" },
  { level: 45, threshold: 40000, title: "VIP" },
  { level: 46, threshold: 42000, title: "VIP" },
  { level: 47, threshold: 44000, title: "VIP" },
  { level: 48, threshold: 46000, title: "VIP" },
  { level: 49, threshold: 48000, title: "VIP" },
  { level: 50, threshold: 50000, title: "VIP" },
  { level: 51, threshold: 61000, title: "SVIP 1" },
  { level: 52, threshold: 65000, title: "SVIP 1" },
  { level: 53, threshold: 69000, title: "SVIP 1" },
  { level: 54, threshold: 72000, title: "SVIP 1" },
  { level: 55, threshold: 75000, title: "SVIP 1" },
  { level: 56, threshold: 77000, title: "SVIP 1" },
  { level: 57, threshold: 79000, title: "SVIP 1" },
  { level: 58, threshold: 81000, title: "SVIP 1" },
  { level: 59, threshold: 85000, title: "SVIP 1" },
  { level: 60, threshold: 90000, title: "SVIP 1" },
  { level: 61, threshold: 110000, title: "SVIP 2" },
  { level: 62, threshold: 120000, title: "SVIP 2" },
  { level: 63, threshold: 130000, title: "SVIP 2" },
  { level: 64, threshold: 140000, title: "SVIP 2" },
  { level: 65, threshold: 150000, title: "SVIP 2" },
  { level: 66, threshold: 160000, title: "SVIP 2" },
  { level: 67, threshold: 170000, title: "SVIP 2" },
  { level: 68, threshold: 180000, title: "SVIP 2" },
  { level: 69, threshold: 190000, title: "SVIP 2" },
  { level: 70, threshold: 200000, title: "SVIP 2" },
  { level: 71, threshold: 250000, title: "SVIP 3" },
  { level: 72, threshold: 260000, title: "SVIP 3" },
  { level: 73, threshold: 270000, title: "SVIP 3" },
  { level: 74, threshold: 280000, title: "SVIP 3" },
  { level: 75, threshold: 290000, title: "SVIP 3" },
  { level: 76, threshold: 300000, title: "SVIP 3" },
  { level: 77, threshold: 320000, title: "SVIP 3" },
  { level: 78, threshold: 340000, title: "SVIP 3" },
  { level: 79, threshold: 360000, title: "SVIP 3" },
  { level: 80, threshold: 400000, title: "SVIP 3" },
  { level: 81, threshold: 450000, title: "SVIP 4" },
  { level: 82, threshold: 480000, title: "SVIP 4" },
  { level: 83, threshold: 510000, title: "SVIP 4" },
  { level: 84, threshold: 540000, title: "SVIP 4" },
  { level: 85, threshold: 580000, title: "SVIP 4" },
  { level: 86, threshold: 615000, title: "SVIP 4" },
  { level: 87, threshold: 650000, title: "SVIP 4" },
  { level: 88, threshold: 700000, title: "SVIP 4" },
  { level: 89, threshold: 750000, title: "SVIP 4" },
  { level: 90, threshold: 800000, title: "SVIP 4" },
  { level: 91, threshold: 900000, title: "SVIP 5" },
  { level: 92, threshold: 1000000, title: "SVIP 5" },
  { level: 93, threshold: 1100000, title: "SVIP 5" },
  { level: 94, threshold: 1200000, title: "SVIP 5" },
  { level: 95, threshold: 1300000, title: "SVIP 5" },
  { level: 96, threshold: 1500000, title: "SVIP 5" },
  { level: 97, threshold: 1800000, title: "SVIP 5" },
  { level: 98, threshold: 2100000, title: "SVIP 5" },
  { level: 99, threshold: 2300000, title: "SVIP 5" },
  { level: 100, threshold: 2500000, title: "SVIP 5" },
];

/**
 * Helper to calculate level based on coins purchased
 * @param {number} purchasedCoins 
 * @returns {number} Level (1-100)
 */
const calculateLevel = (purchasedCoins) => {
  let userLevel = 1;
  for (let i = levelThresholds.length - 1; i >= 0; i--) {
    if (purchasedCoins >= levelThresholds[i].threshold) {
      userLevel = levelThresholds[i].level;
      break;
    }
  }
  return userLevel;
};

const vipLevelThresholds = [
  { level: 1, reqExp: 9000 },
  { level: 2, reqExp: 18000 },
  { level: 3, reqExp: 27000 },
  { level: 4, reqExp: 36000 },
  { level: 5, reqExp: 45000 },
  { level: 6, reqExp: 54000 },
  { level: 7, reqExp: 63000 },
  { level: 8, reqExp: 72000 },
  { level: 9, reqExp: 81000 },
  { level: 10, reqExp: 90000 },
  { level: 11, reqExp: 99000 },
  { level: 12, reqExp: 108000 },
  { level: 13, reqExp: 117000 },
  { level: 14, reqExp: 126000 },
  { level: 15, reqExp: 135000 },
  { level: 16, reqExp: 144000 },
];

const calculateVipLevel = (vipExp) => {
  let vipLevel = 0;
  for (let i = vipLevelThresholds.length - 1; i >= 0; i--) {
    if (vipExp >= vipLevelThresholds[i].reqExp) {
      vipLevel = vipLevelThresholds[i].level;
      break;
    }
  }
  return vipLevel;
};

module.exports = { levelThresholds, calculateLevel, vipLevelThresholds, calculateVipLevel };

