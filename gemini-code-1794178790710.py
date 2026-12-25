import os
import shutil
import json

# --- CONFIGURATION DES CHEMINS ---
source_base_dir = "bin"
source_data_dir = os.path.join(source_base_dir, "assets", "data")
source_music_dir = os.path.join(source_base_dir, "assets", "music")

# Nouveau dossier de destination : Troubleshootin
export_mod_dir = os.path.join("export", "release", "windows", "bin", "content", "Troubleshootin")
export_songs_dir = os.path.join(export_mod_dir, "songs")
export_data_dir = os.path.join(export_mod_dir, "data") # Dossier pour le freeplay.json

def process_charts():
    if not os.path.exists(source_data_dir):
        print(f"Erreur: Le dossier source {source_data_dir} est introuvable.")
        return

    print("Début de l'exportation vers Troubleshootin...\n")

    # Création des dossiers maîtres
    os.makedirs(export_songs_dir, exist_ok=True)
    os.makedirs(export_data_dir, exist_ok=True)

    migrated_songs = []

    for song_name in os.listdir(source_data_dir):
        song_folder_path = os.path.join(source_data_dir, song_name)
        
        if not os.path.isdir(song_folder_path):
            continue
            
        print(f"Traitement de : {song_name}")
        
        dest_song_dir = os.path.join(export_songs_dir, song_name)
        dest_song_data = os.path.join(dest_song_dir, "data")
        dest_song_audio = os.path.join(dest_song_dir, "audio")
        
        os.makedirs(dest_song_data, exist_ok=True)
        os.makedirs(dest_song_audio, exist_ok=True)
        
        # --- 1. MIGRATION DES FICHIERS JSON (CHARTS) ---
        icon_name = "face"
        found_difficulties = []
        
        for file in os.listdir(song_folder_path):
            if file.endswith(".json"):
                src_json_path = os.path.join(song_folder_path, file)
                dest_json_name = file
                diff_name = ""
                
                # Formatage standard Codename
                if file == f"{song_name}.json":
                    dest_json_name = "normal.json"
                    diff_name = "Normal"
                elif file == f"{song_name}-easy.json":
                    dest_json_name = "easy.json"
                    diff_name = "Easy"
                elif file == f"{song_name}-hard.json":
                    dest_json_name = "hard.json"
                    diff_name = "Hard"
                else:
                    # Garder le nom pour d'autres difficultés alt
                    diff_part = file.replace(f"{song_name}-", "").replace(".json", "")
                    diff_name = diff_part.title()
                
                if diff_name and diff_name not in found_difficulties:
                    found_difficulties.append(diff_name)
                
                shutil.copy2(src_json_path, os.path.join(dest_song_data, dest_json_name))
                
                try:
                    with open(src_json_path, 'r', encoding='utf-8') as f:
                        chart_data = json.load(f)
                        if "song" in chart_data and "player2" in chart_data["song"]:
                            icon_name = chart_data["song"]["player2"]
                except Exception:
                    pass
                    
        # Trie les difficultés dans l'ordre classique
        sort_order = {"Easy": 0, "Normal": 1, "Hard": 2}
        found_difficulties.sort(key=lambda d: sort_order.get(d, 99))
        
        if not found_difficulties:
            found_difficulties = ["Normal"]
                
        # --- 2. GÉNÉRATION DU META.JSON ---
        meta_data = {
            "songName": song_name,
            "displayName": song_name.replace("-", " ").title(),
            "composers": ["Unknown"],
            "charters": ["Unknown"],
            "freeplayColor": "#FFFFFF",
            "freeplayIcon": icon_name,
            "difficulties": found_difficulties # Permet au code Haxe de savoir quelles diff charger
        }
        
        with open(os.path.join(dest_song_data, "meta.json"), 'w', encoding='utf-8') as meta_file:
            json.dump(meta_data, meta_file, indent=4)
            
        # --- 3. MIGRATION DES FICHIERS AUDIO ---
        inst_file = f"{song_name}_Inst.ogg"
        voices_file = f"{song_name}_Voices.ogg"
        
        src_inst_path = os.path.join(source_music_dir, inst_file)
        src_voices_path = os.path.join(source_music_dir, voices_file)
        
        if os.path.exists(src_inst_path):
            shutil.copy2(src_inst_path, os.path.join(dest_song_audio, "Inst.ogg"))
            
        if os.path.exists(src_voices_path):
            shutil.copy2(src_voices_path, os.path.join(dest_song_audio, "Voices.ogg"))
            
        migrated_songs.append(song_name)
        
    # --- 4. CRÉATION DU FREEPLAY.JSON (ANTI-CRASH HAXE) ---
    freeplay_json_path = os.path.join(export_data_dir, "freeplay.json")
    freeplay_data = {
        "tabs": [
            {
                "title": "Troubleshootin",
                "directory": "Troubleshootin",
                "songs": migrated_songs
            }
        ]
    }
    
    with open(freeplay_json_path, 'w', encoding='utf-8') as fp_file:
        json.dump(freeplay_data, fp_file, indent=4)
        
    print("\n✅ L'exportation est terminée et le fichier freeplay.json a été généré !")

if __name__ == "__main__":
    process_charts()