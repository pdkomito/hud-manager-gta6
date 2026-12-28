-- Italian. How to translate: tools/README.md
return {
    letters = "latin", -- the picture with the letters the VISE kit cannot write
    weekdays = "dom lun mar mer gio ven sab", -- from Sunday
    months = "gen feb mar apr mag giu lug ago set ott nov dic",
    date = "{weekday} {day} {month}", short_date = "{day} {month}",
    texts = {
        ["Body"] = "Corpo",
        ["Silhouette and strength bar, below focus."] = "Sagoma e barra della forza, sotto la concentrazione.",
        ["With the bars"] = "Con le barre",
        ["Always"] = "Sempre",
        ["Never"] = "Mai",
        ["Cardio and focus"] = "Cardio e concentrazione",
        ["Four marks under stamina and focus."] = "Quattro tacche sotto resistenza e concentrazione.",
        ["Hunger and tiredness"] = "Fame e stanchezza",
        ["Two bars that run down until you eat or sleep."] = "Due barre che calano finché non mangi o dormi.",
        ["Date"] = "Data",
        ["Day of the week and date, on the clock line."] = "Giorno della settimana e data, sulla riga dell'ora.",
        ["With the clock"] = "Con l'ora",
        ["Driving"] = "Alla guida",
        ["Weather"] = "Meteo",
        ["Weather and temperature, between the date and the clock."] = "Meteo e temperatura, tra la data e l'ora.",
        ["Clock"] = "Ora",
        ["When the game clock hides, this one completes the line."] =
            "Quando l'ora del gioco scompare, questa completa la riga.",
        ["With the date and weather"] = "Con la data e il meteo",
        ["Only the game's"] = "Solo quella del gioco",
        ["Speed"] = "Velocità",
        ["Next to the fuel, above the minimap."] = "Accanto al carburante, sopra la minimappa.",
        ["With the car panel"] = "Con il pannello",
        ["Engine revs"] = "Giri motore",
        ["A ring like the fuel one, with the gear."] = "Come l'anello del carburante, con la marcia.",
        ["Driving, without the gear"] = "Alla guida, senza marcia",
        ["Fuel"] = "Carburante",
        ["How far the tank still takes you."] = "Autonomia rimasta nel serbatoio.",
        ["Driving, without the distance"] = "Alla guida, senza distanza",
        ["Relationship"] = "Relazione",
        ["Of the duo, next to the minimap."] = "Quella della coppia, accanto alla minimappa.",
        ["Criminal profile"] = "Profilo criminale",
        ["One for each character."] = "Uno per ogni personaggio.",
        ["Cooldown"] = "Attesa",
        ["Time left until you can switch."] = "Il tempo che manca per poter cambiare.",
        ["Units"] = "Unità",
        ["Speed and temperature."] = "Velocità e temperatura.",
        ["Same as the game"] = "Come nel gioco",
        ["km/h and °C"] = "km/h e °C",
        ["mph and °F"] = "mph e °F",
        ["Clock format"] = "Formato dell'ora",
        ["For the clock the mod shows."] = "Per l'ora mostrata dalla mod.",
        ["24-hour"] = "24 ore",
        ["12-hour"] = "12 ore",
        ["Minimap size"] = "Dimensione della minimappa",
        ["Tells the mod where the minimap ends."] = "Indica alla mod dove finisce la minimappa.",
        ["Normal"] = "Normale",
        ["Large"] = "Grande",
        ["Car"] = "Auto",
        ["Profile and cooldown"] = "Profilo e attesa",
        ["Back"] = "Indietro",
        ["Exit"] = "Esci",
        ["Select"] = "Seleziona",
        ["Move"] = "Sposta",
        ["Smaller"] = "Riduci",
        ["Larger"] = "Ingrandisci",
        ["Next"] = "Successivo",
        ["Original"] = "Originale",
        ["Done"] = "Fatto",
        ["Horizontal"] = "Orizzontale",
        ["To the left or to the right."] = "A sinistra o a destra.",
        ["Vertical"] = "Verticale",
        ["Up or down."] = "In alto o in basso.",
        ["Size"] = "Misura",
        ["100 is the size of the game."] = "100 è la misura del gioco.",
        ["Move on screen"] = "Sposta sullo schermo",
        ["Changes the position and size of each part on screen."] =
            "Cambia posizione e misura di ogni elemento sullo schermo.",
        ["Overall size"] = "Misura generale",
        ["Everything the mod shows. 100 is the size of the game."] =
            "Tutto ciò che la mod mostra. 100 è la misura del gioco.",
        ["Restore defaults"] = "Ripristina",
        ["Puts every part back in its position and size."] = "Riporta ogni elemento alla sua posizione e misura.",
        ["Show"] = "Mostra",
        ["Position and size"] = "Posizione e misura",
        ["Profile"] = "Profilo",
        ["General"] = "Generali",
        ["Bars"] = "Barre",
        ["Minimap"] = "Minimappa",
        ["Duo"] = "Coppia",
        ["Physique below focus"] = "Fisico sotto la concentrazione",
        ["Shows the body silhouette and the strength bar under the health, stamina and focus bars."] =
            "Mostra la sagoma del corpo e la barra della forza sotto le barre di salute, resistenza e concentrazione.",
        ["Cardio and focus levels"] = "Livelli di cardio e concentrazione",
        ["Shows four marks under the stamina and focus bars, with the training level of the Fitness app."] =
            "Mostra quattro tacche sotto le barre di resistenza e concentrazione, con il livello di allenamento "
            .. "dell'app Fitness.",
        ["Date and weather on the minimap"] = "Data e meteo sulla minimappa",
        ["Shows the date, the weather and the temperature inside the minimap, on the clock line."] =
            "Mostra la data, il meteo e la temperatura nella minimappa, sulla riga dell'ora.",
        ["Speed in the car"] = "Velocità in auto",
        ["Shows the speed next to the engine and fuel icons."] =
            "Mostra la velocità accanto alle icone del motore e del carburante.",
        ["Engine revs and gear"] = "Giri del motore e marcia",
        ["Shows the engine revs in a ring like the fuel one, with the gear in its corner."] =
            "Mostra i giri del motore in un anello come quello del carburante, con la marcia nell'angolo.",
        ["Fuel and range in the car"] = "Carburante e autonomia in auto",
        ["Keeps the fuel ring on screen while you drive, with the distance the tank still covers next to it."] =
            "Tiene l'anello del carburante sullo schermo mentre guidi, con accanto la distanza che puoi ancora "
            .. "percorrere.",
        ["Relationship, profile and cooldown"] = "Relazione, profilo e attesa",
        ["Shows, to the right of the minimap, the relationship of the duo, the criminal profile of each one "
            .. "and the time left until you can switch."] =
            "Mostra, a destra della minimappa, la relazione della coppia, il profilo criminale di ciascuno e il "
            .. "tempo che manca per poter cambiare.",
        ["All options on exit"] = "Tutte le opzioni all'uscita",
        ["When you leave this menu, every option of HUD Manager opens, with the position and size of each part. "
            .. "On the keyboard, F3 does the same."] =
            "Quando esci da questo menu si aprono tutte le opzioni di HUD Manager, con posizione e misura di ogni "
            .. "elemento. Sulla tastiera, F3 fa lo stesso.",
    },
}
