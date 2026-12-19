class HostComment1 {
  String message;
  String user;
  String image;

  HostComment1(
      {required this.message, required this.user, required this.image});
}

List emojicount = [""];
List emojiImage = [];

List<String> commentUser = [
  "https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=200&q=80",
  "https://images.unsplash.com/photo-1552058544-f2b08422138a?w=200&q=80",
  "https://images.unsplash.com/photo-1554151228-14d9def656e4?w=200&q=80",
  "https://images.unsplash.com/photo-1500048993953-d23a436266cf?w=200&q=80",
  "https://images.unsplash.com/photo-1599566150163-29194dcaad36?w=200&q=80",
  "https://images.unsplash.com/photo-1580489944761-15a19d654956?w=200&q=80",
  "https://images.unsplash.com/photo-1500259783852-0ca9ce8a64dc?w=200&q=80",
  "https://images.unsplash.com/photo-1555952517-2e8e729e0b44?w=200&q=80",
  "https://images.unsplash.com/photo-1542206395-9feb3edaa68d?w=200&q=80",
  "https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=200&q=80",
];

List<String> usrLevel = [
  "Aarav_18",
  "Priya.Sharma",
  "Rohan_27",
  "Neha.Gupta",
  "Vikram_Live",
  "Ananya.K",
  "DJ_Raj",
  "Simran99",
  "KartikB",
  "MeghnaS",
  "LiveFan_01",
  "StarWatch_X",
];

List<HostComment1> hostCommentList = [
  HostComment1(message: "Joined", user: usrLevel[0], image: commentUser[0]),
  HostComment1(message: "😍 You look amazing!", user: usrLevel[1], image: commentUser[1]),
  HostComment1(message: "🔥🔥🔥", user: usrLevel[2], image: commentUser[2]),
  HostComment1(message: "Joined", user: usrLevel[3], image: commentUser[3]),
  HostComment1(message: "First time here and already loving it!", user: usrLevel[4], image: commentUser[4]),
  HostComment1(message: "💎💎💎", user: usrLevel[5], image: commentUser[5]),
  HostComment1(message: "How long are you live today?", user: usrLevel[6], image: commentUser[6]),
  HostComment1(message: "Joined", user: usrLevel[7], image: commentUser[7]),
  HostComment1(message: "Can you say hi to me?", user: usrLevel[8], image: commentUser[8]),
  HostComment1(message: "Your energy is amazing! ✨", user: usrLevel[9], image: commentUser[9]),
  HostComment1(message: "Joined", user: usrLevel[10], image: commentUser[0]),
  HostComment1(message: "❤️❤️❤️", user: usrLevel[11], image: commentUser[1]),
  HostComment1(message: "Keep going! We love you!", user: usrLevel[0], image: commentUser[2]),
  HostComment1(message: "HAHAHA 😂😂", user: usrLevel[2], image: commentUser[3]),
  HostComment1(message: "Joined", user: usrLevel[6], image: commentUser[4]),
  HostComment1(message: "You're the best host on here!", user: usrLevel[1], image: commentUser[5]),
  HostComment1(message: "Sending love from Mumbai 🥰", user: usrLevel[4], image: commentUser[6]),
  HostComment1(message: "🎉🎉🎉", user: usrLevel[3], image: commentUser[7]),
  HostComment1(message: "You're so talented 🌟", user: usrLevel[7], image: commentUser[8]),
  HostComment1(message: "Joined", user: usrLevel[9], image: commentUser[9]),
  HostComment1(message: "Can we see your dancing?", user: usrLevel[5], image: commentUser[0]),
  HostComment1(message: "👏👏👏", user: usrLevel[11], image: commentUser[1]),
  HostComment1(message: "India is watching 🇮🇳", user: usrLevel[8], image: commentUser[2]),
  HostComment1(message: "Omg this is so good 🙌", user: usrLevel[10], image: commentUser[3]),
  HostComment1(message: "Joined", user: usrLevel[2], image: commentUser[4]),
  HostComment1(message: "😘😘😘", user: usrLevel[6], image: commentUser[5]),
  HostComment1(message: "Your smile is everything 💫", user: usrLevel[0], image: commentUser[6]),
  HostComment1(message: "Gift incoming! 🎁", user: usrLevel[4], image: commentUser[7]),
  HostComment1(message: "Joined", user: usrLevel[3], image: commentUser[8]),
  HostComment1(message: "This is my favourite live 🏆", user: usrLevel[1], image: commentUser[9]),
  HostComment1(message: "🌹🌹 for you!", user: usrLevel[9], image: commentUser[0]),
  HostComment1(message: "Hello from Delhi! 👋", user: usrLevel[7], image: commentUser[1]),
  HostComment1(message: "Joined", user: usrLevel[5], image: commentUser[2]),
  HostComment1(message: "We need more people like you! 🤩", user: usrLevel[11], image: commentUser[3]),
  HostComment1(message: "💯💯💯", user: usrLevel[2], image: commentUser[4]),
  HostComment1(message: "Your live is so fun!", user: usrLevel[8], image: commentUser[5]),
  HostComment1(message: "Joined", user: usrLevel[10], image: commentUser[6]),
  HostComment1(message: "Keep smiling 😊", user: usrLevel[0], image: commentUser[7]),
  HostComment1(message: "🥳🥳🥳", user: usrLevel[6], image: commentUser[8]),
  HostComment1(message: "Sending 100 roses 🌹", user: usrLevel[4], image: commentUser[9]),
  HostComment1(message: "Joined", user: usrLevel[3], image: commentUser[0]),
  HostComment1(message: "You light up the room ✨", user: usrLevel[1], image: commentUser[1]),
  HostComment1(message: "💖💖💖", user: usrLevel[7], image: commentUser[2]),
  HostComment1(message: "Cheering you on from Bangalore! 🙌", user: usrLevel[9], image: commentUser[3]),
  HostComment1(message: "Never stop streaming 🎥", user: usrLevel[5], image: commentUser[4]),
  HostComment1(message: "Joined", user: usrLevel[11], image: commentUser[5]),
  HostComment1(message: "You're absolutely stunning 🌸", user: usrLevel[2], image: commentUser[6]),
  HostComment1(message: "Haha love the vibe 😂", user: usrLevel[8], image: commentUser[7]),
  HostComment1(message: "🔥🔥 on fire today!", user: usrLevel[10], image: commentUser[8]),
  HostComment1(message: "Joined", user: usrLevel[0], image: commentUser[9]),
  HostComment1(message: "Shoutout please! 🙏", user: usrLevel[4], image: commentUser[0]),
  HostComment1(message: "💎💎 gift sent!", user: usrLevel[6], image: commentUser[1]),
  HostComment1(message: "My favourite person on this app ❤️", user: usrLevel[1], image: commentUser[2]),
  HostComment1(message: "Joined", user: usrLevel[3], image: commentUser[3]),
  HostComment1(message: "So funny 😭😭😭", user: usrLevel[7], image: commentUser[4]),
  HostComment1(message: "You're a star ⭐", user: usrLevel[5], image: commentUser[5]),
  HostComment1(message: "Hi from Chennai 🌊", user: usrLevel[9], image: commentUser[6]),
  HostComment1(message: "Joined", user: usrLevel[11], image: commentUser[7]),
  HostComment1(message: "👑 Queen/King of live!", user: usrLevel[2], image: commentUser[8]),
  HostComment1(message: "First time watching, already a fan! 🎉", user: usrLevel[8], image: commentUser[9]),
];

List<HostComment1> dummyCommentList1 = [];
