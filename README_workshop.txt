[h1]ACRE Extended[/h1]
ACRE Extended adds two things to [url=https://github.com/IDI-Systems/acre2]ACRE2[/url]: on-screen feedback about the languages people speak (Babel), and radio relays that carry transmissions further.

[quote]
[b]Note[/b]
Early version. Features and settings can still change, and multiplayer is not tested yet. See Known limits.
[/quote]

[h2]Babel feedback[/h2]
With ACRE2's Babel, a mission can give players different languages. ACRE Extended shows you who speaks what:

[list]
[*][b]Speaker icon[/b] - an icon above people near you who speak a language other than the one you currently speak. It shows which language it is, or that you don't know it.
[*][b]Radio[/b] - the language of a foreign radio transmission, at the side of the screen.
[*][b]Own language reminder[/b] - a hint while you speak a language that isn't your own, so you don't forget to switch back.
[/list]

There is nothing to place in the mission: it works wherever Babel is set up. Each player can turn the parts on and off in the addon options.

[h2]Radio relays[/h2]
A relay picks up a radio transmission and passes it on. Two radios that can't reach each other, for example because of a mountain between them, can talk if both reach the relay. Players use their radios as usual; ACRE Extended uses the relay whenever it gives a better signal than the direct path.

[h3]Relay towers[/h3]
For mission makers and Zeus:

[olist]
[*]In the 3DEN editor or in Zeus, open the objects under [b]ACRE Extended > Radio Relays[/b].
[*]Place a [b]Radio Relay (Medium)[/b] or a [b]Radio Relay (Large)[/b]. The large one has a higher antenna and more power.
[*]Put it on high ground, with as few hills as possible between the relay and the players.
[/olist]

The relay works from the start of the mission. Its radios are on a terminal at the foot of the tower. A destroyed tower stops relaying.

[h3]Relay case[/h3]
A relay that players carry and set up themselves. You need a [b]Relay Case[/b], a [b]PRC-117F, PRC-152 or PRC-148[/b], and an ACRE2 [b]ground spike antenna[/b], with or without its mast. The case needs a larger backpack.

[olist]
[*]Set up the case: ACE self-interaction > [b]Equipment > Deploy relay case[/b].
[*]Set up the ground spike within 10 m of the case.
[*]Mount the radio in the case and switch it on.
[*]Interact with the case: [b]Connect to ground spike[/b].
[/olist]

To take it with you again, take the radio out and choose [b]Pack up relay case[/b]. Mission makers can also place the case in 3DEN, with a radio and the ground spike connected from the start.

[h2]Known limits[/h2]
[list]
[*]Multiplayer and dedicated servers are not tested yet.
[*]A relay passes on every frequency. You can't limit it to one channel or one side.
[*]A transmission goes over one relay at most. Relays don't pass on to other relays.
[/list]

[h2]Requirements[/h2]
[list]
[*][url=https://steamcommunity.com/workshop/filedetails/?id=450814997]CBA_A3[/url]
[*][url=https://steamcommunity.com/workshop/filedetails/?id=751965892]ACRE2[/url]
[*][url=https://steamcommunity.com/workshop/filedetails/?id=463939057]ACE3[/url] for the relay case, and to use the radios of a relay tower. Babel feedback and the towers themselves work without it.
[/list]
