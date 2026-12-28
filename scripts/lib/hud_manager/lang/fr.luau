-- French. How to translate: tools/README.md
return {
    letters = "latin", -- the picture with the letters the VISE kit cannot write
    weekdays = "dim lun mar mer jeu ven sam", -- from Sunday
    months = "janv févr mars avr mai juin juil août sept oct nov déc",
    date = "{weekday} {day} {month}", short_date = "{day} {month}",
    texts = {
        ["Body"] = "Corps",
        ["Silhouette and strength bar, below focus."] = "Silhouette et force, sous la concentration.",
        ["With the bars"] = "Avec les barres",
        ["Always"] = "Toujours",
        ["Never"] = "Jamais",
        ["Cardio and focus"] = "Cardio et concentration",
        ["Four marks under stamina and focus."] = "Quatre repères, sous endurance et concentration.",
        ["Hunger and tiredness"] = "Faim et fatigue",
        ["Two bars that run down until you eat or sleep."] = "Deux barres qui baissent sans repas ni sommeil.",
        ["Date"] = "Date",
        ["Day of the week and date, on the clock line."] = "Jour de la semaine et date, sur la ligne de l'heure.",
        ["With the clock"] = "Avec l'heure",
        ["Driving"] = "Au volant",
        ["Weather"] = "Météo",
        ["Weather and temperature, between the date and the clock."] =
            "Météo et température, entre la date et l'heure.",
        ["Clock"] = "Heure",
        ["When the game clock hides, this one completes the line."] =
            "Quand l'heure du jeu disparaît, celle-ci complète la ligne.",
        ["With the date and weather"] = "Avec la date et la météo",
        ["Only the game's"] = "Seulement celle du jeu",
        ["Speed"] = "Vitesse",
        ["Next to the fuel, above the minimap."] = "Près du carburant, au-dessus de la mini-carte.",
        ["With the car panel"] = "Avec le panneau",
        ["Engine revs"] = "Régime moteur",
        ["A ring like the fuel one, with the gear."] = "Comme l'anneau du carburant, avec le rapport.",
        ["Driving, without the gear"] = "Au volant, sans rapport",
        ["Fuel"] = "Carburant",
        ["How far the tank still takes you."] = "Autonomie restante du réservoir.",
        ["Driving, without the distance"] = "Au volant, sans distance",
        ["Relationship"] = "Relation",
        ["Of the duo, next to the minimap."] = "Celle du duo, à côté de la mini-carte.",
        ["Criminal profile"] = "Profil criminel",
        ["One for each character."] = "Celui de chaque personnage.",
        ["Cooldown"] = "Attente",
        ["Time left until you can switch."] = "Le temps restant avant de pouvoir changer.",
        ["Units"] = "Unités",
        ["Speed and temperature."] = "Vitesse et température.",
        ["Same as the game"] = "Comme le jeu",
        ["km/h and °C"] = "km/h et °C",
        ["mph and °F"] = "mph et °F",
        ["Clock format"] = "Format de l'heure",
        ["For the clock the mod shows."] = "Pour l'heure affichée par le mod.",
        ["24-hour"] = "24 heures",
        ["12-hour"] = "12 heures",
        ["Minimap size"] = "Taille de la mini-carte",
        ["Tells the mod where the minimap ends."] = "Indique au mod où la mini-carte se termine.",
        ["Normal"] = "Normale",
        ["Large"] = "Grande",
        ["Car"] = "Voiture",
        ["Profile and cooldown"] = "Profil et attente",
        ["Back"] = "Retour",
        ["Exit"] = "Quitter",
        ["Select"] = "Choisir",
        ["Move"] = "Déplacer",
        ["Smaller"] = "Réduire",
        ["Larger"] = "Agrandir",
        ["Next"] = "Suivant",
        ["Original"] = "Origine",
        ["Done"] = "Terminé",
        ["Horizontal"] = "Horizontal",
        ["To the left or to the right."] = "À gauche ou à droite.",
        ["Vertical"] = "Vertical",
        ["Up or down."] = "Vers le haut ou le bas.",
        ["Size"] = "Taille",
        ["100 is the size of the game."] = "100 est la taille du jeu.",
        ["Move on screen"] = "Déplacer à l'écran",
        ["Changes the position and size of each part on screen."] =
            "Change la place et la taille de chaque élément à l'écran.",
        ["Overall size"] = "Taille générale",
        ["Everything the mod shows. 100 is the size of the game."] =
            "Tout ce que le mod affiche. 100 est la taille du jeu.",
        ["Restore defaults"] = "Rétablir",
        ["Puts every part back in its position and size."] = "Remet chaque élément à sa place et à sa taille.",
        ["Show"] = "Afficher",
        ["Position and size"] = "Place et taille",
        ["Profile"] = "Profil",
        ["General"] = "Général",
        ["Bars"] = "Barres",
        ["Minimap"] = "Mini-carte",
        ["Duo"] = "Duo",
        ["Physique below focus"] = "Physique sous la concentration",
        ["Shows the body silhouette and the strength bar under the health, stamina and focus bars."] =
            "Affiche la silhouette du corps et la barre de force sous les barres de santé, d'endurance et de "
            .. "concentration.",
        ["Cardio and focus levels"] = "Niveaux de cardio et de concentration",
        ["Shows four marks under the stamina and focus bars, with the training level of the Fitness app."] =
            "Affiche quatre repères sous les barres d'endurance et de concentration, avec le niveau "
            .. "d'entraînement de l'appli Fitness.",
        ["Date and weather on the minimap"] = "Date et météo sur la mini-carte",
        ["Shows the date, the weather and the temperature inside the minimap, on the clock line."] =
            "Affiche la date, la météo et la température dans la mini-carte, sur la ligne de l'heure.",
        ["Speed in the car"] = "Vitesse en voiture",
        ["Shows the speed next to the engine and fuel icons."] =
            "Affiche la vitesse à côté des icônes du moteur et du carburant.",
        ["Engine revs and gear"] = "Régime moteur et rapport",
        ["Shows the engine revs in a ring like the fuel one, with the gear in its corner."] =
            "Affiche le régime moteur dans un anneau comme celui du carburant, avec le rapport dans le coin.",
        ["Fuel and range in the car"] = "Carburant et autonomie en voiture",
        ["Keeps the fuel ring on screen while you drive, with the distance the tank still covers next to it."] =
            "Garde l'anneau du carburant à l'écran pendant que vous conduisez, avec la distance encore possible "
            .. "à côté.",
        ["Relationship, profile and cooldown"] = "Relation, profil et attente",
        ["Shows, to the right of the minimap, the relationship of the duo, the criminal profile of each one "
            .. "and the time left until you can switch."] =
            "Affiche, à droite de la mini-carte, la relation du duo, le profil criminel de chacun et le temps "
            .. "restant avant de pouvoir changer.",
        ["All options on exit"] = "Toutes les options en sortant",
        ["When you leave this menu, every option of HUD Manager opens, with the position and size of each part. "
            .. "On the keyboard, F3 does the same."] =
            "En quittant ce menu, toutes les options de HUD Manager s'ouvrent, avec la place et la taille de chaque "
            .. "élément. Au clavier, F3 fait la même chose.",
    },
}
