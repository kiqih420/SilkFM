#ifndef SILKFM_CORE_H
#define SILKFM_CORE_H

#include <stdint.h>
#include <stdbool.h>

char *pt_refresh_profile(void);
char *pt_create_qr(void);
char *pt_check_qr(const char *unikey);
char *pt_login_cookie(const char *raw);
char *pt_logout(void);
char *pt_personal_fm(void);
char *pt_search(const char *keyword);
char *pt_song_url(int64_t song_id);
char *pt_lyrics(int64_t song_id);
char *pt_liked_ids(int64_t user_id);
char *pt_liked_tracks(int64_t user_id);
char *pt_user_playlists(int64_t user_id);
char *pt_playlist_tracks(int64_t playlist_id);
char *pt_toggle_like(int64_t song_id, bool like);
void pt_free_string(char *ptr);

#endif
