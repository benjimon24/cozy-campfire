extends RefCounted
## What each kind of object offers a villager. Objects advertise and villagers choose.
## pays: need -> points when the visit is finished. traits: who likes it best.
## slots: how many can use it at once. seat: uses the object's own seats.
## whole: needs every seat, so a nap blocks sitting. act: an action or expression.
const OFFERS:={
	"bench":[
		{"name":"sit","seat":true,"seconds":13.,"pays":{"energy":20,"comfort":26},"traits":["Cozy","Romantic"],"lines":["Just for a minute.","My feet say thank you."]},
		{"name":"nap_across","seat":true,"whole":true,"seconds":18.,"pays":{"energy":44,"comfort":8},"traits":["Cozy"],"below":{"energy":45.},"act":"Doze","lines":["Five minutes…"]}],
	"tea_set":[{"name":"drink","slots":2,"seconds":7.,"pays":{"comfort":26,"energy":12,"hunger":5},"traits":["Cozy","Proper"],"act":"sip","lines":["A proper cup of tea."]}],
	"fountain":[
		{"name":"watch","slots":4,"seconds":9.,"pays":{"comfort":18,"fun":12},"traits":["Romantic","Curious"],"act":"Wonder","lines":["Listen to that water.","I made a wish."]},
		{"name":"splash","slots":2,"seconds":6.,"pays":{"fun":26},"traits":["Cheerful","Mischievous"],"act":"Giggle","lines":["Splash!","Ooh, it's cold!"]}],
	"notice_board":[{"name":"inspect","slots":2,"seconds":8.,"pays":{"fun":18,"social":10},"traits":["Curious","Bookish"],"act":"read","lines":["Anything new today?","Someone's lost a mitten."]}],
	"signpost":[{"name":"inspect","slots":1,"seconds":6.,"pays":{"fun":14},"traits":["Bookish","Curious"],"act":"read","lines":["That way. Definitely."]}],
	"washing_line":[{"name":"inspect","slots":1,"seconds":6.,"pays":{"comfort":14,"fun":8},"traits":["Crafty","Proper"],"act":"reach","lines":["Nearly dry."]}],
	"harvest_wagon":[{"name":"inspect","slots":2,"seconds":6.,"pays":{"fun":15,"comfort":6},"traits":["Foodie","Green"],"act":"sniff","lines":["What a pumpkin!"]}],
	"handcart":[{"name":"inspect","slots":1,"seconds":6.,"pays":{"fun":15},"traits":["Crafty","Athletic"],"act":"reach","lines":["Good solid wheels."]}],
	"carrot_bed":[{"name":"tend","slots":2,"seconds":8.,"pays":{"fun":20,"comfort":12},"traits":["Green","Foodie"],"act":"reach","lines":["Grow, grow, grow.","Hello down there."]}],
	"hydrangea_bed":[{"name":"smell","slots":2,"seconds":6.,"pays":{"comfort":18,"fun":10},"traits":["Romantic","Green"],"act":"sniff","lines":["Mmm, lovely.","Blue ones are my favourite."]}],
	"flower_cart":[{"name":"smell","slots":2,"seconds":6.,"pays":{"comfort":14,"fun":14},"traits":["Romantic","Proper"],"act":"sniff","lines":["One of each, please."]}],
	"boulder":[{"name":"watch_river","slots":1,"seconds":14.,"pays":{"solitude":34,"comfort":12},"traits":["Timid","Bookish"],"act":"Cozy","lines":["Quiet here.",""]}],
	"little_pine":[{"name":"rest_in_shade","slots":1,"seconds":12.,"pays":{"solitude":28,"energy":8,"comfort":8},"traits":["Timid","Cozy"],"act":"Stretch","lines":["Nice and shady."]}],
	"campfire":[{"name":"warm_hands","slots":4,"seconds":10.,"pays":{"comfort":28,"social":8},"traits":["Cozy","Musical"],"act":"Cozy","lines":["Toasty!"]}],
	"ball":[{"name":"kick","slots":1,"seconds":2.,"pays":{"fun":34},"traits":["Athletic","Cheerful"],"act":"","lines":["My turn!"]}],
	"guitar":[{"name":"play_music","slots":1,"seconds":8.,"pays":{"fun":30},"traits":["Musical"],"act":"Sing","lines":["La la la!"]}],
	"peach_stall":[{"name":"eat","slots":2,"seconds":5.,"pays":{"hunger":38},"traits":["Foodie"],"below":{"hunger":26.},"act":"eat","lines":["Just one peach. I'm starving!"]}],
	"bakery":[{"name":"eat","slots":2,"seconds":5.,"pays":{"hunger":38},"traits":["Foodie"],"below":{"hunger":26.},"act":"eat","lines":["One bun. Lunch was ages ago."]}],
	# A dish set down anywhere is a picnic for someone peckish.
	"dish_fruit_bowl":[{"name":"eat","slots":2,"seconds":5.,"pays":{"hunger":45,"comfort":8},"traits":["Foodie"],"below":{"hunger":50.},"act":"eat","lines":["Is this for anyone?","Mmm!"]}],
}
## Kinds that work just like another.
const SAME:={"log":"bench","stool":"bench","tomato_bed":"carrot_bed","daisy_bed":"hydrangea_bed","daisy_tub":"hydrangea_bed","flowers":"hydrangea_bed","lavender_planter":"hydrangea_bed","flower_barrel":"hydrangea_bed","flower_pots":"hydrangea_bed","maple":"little_pine","cherry":"little_pine","orchard":"little_pine","tall_boulder":"boulder","supper_table":"bench","dish_peach_pie":"dish_fruit_bowl","dish_berry_tart":"dish_fruit_bowl","dish_carrot_soup":"dish_fruit_bowl","dish_tomato_stew":"dish_fruit_bowl","dish_mushroom_toast":"dish_fruit_bowl"}
const PEOPLE:={
	"visit":{"name":"visit","seconds":3.,"pays":{"social":30,"fun":6},"traits":["Chatty","Cheerful"],"shy":["Timid"]},
	"listen":{"name":"listen","seconds":8.,"pays":{"fun":28,"comfort":8,"social":6},"traits":["Musical","Romantic"],"lines":["I love this one."]},
}
## Three or four words that decide what a villager enjoys, and the dish they love most.
const TRAITS:={
	"squirrel":["Cheerful","Foodie","Chatty"],"sheep":["Proper","Cozy","Crafty"],"dog":["Athletic","Chatty","Foodie"],
	"fox":["Musical","Romantic","Mischievous"],"raccoon":["Curious","Crafty","Mischievous"],"cat":["Cozy","Mischievous","Green"],
	"bear":["Foodie","Cozy","Cheerful"],"bird":["Musical","Chatty","Cheerful"],"penguin":["Timid","Green","Curious"],"owl":["Curious","Proper","Bookish"],
}
## How much faster (or slower) a need runs down for someone with that trait.
const PACE:={"Athletic":{"energy":.7,"fun":1.4},"Chatty":{"social":1.5},"Timid":{"social":.6,"solitude":1.7},"Cozy":{"comfort":1.4},"Foodie":{"hunger":1.12},"Mischievous":{"fun":1.4},"Cheerful":{"social":1.2},"Bookish":{"solitude":1.3},"Curious":{"fun":1.2}}

static func at(kind:String)->Array:
	return OFFERS.get(SAME.get(kind,kind),[])
