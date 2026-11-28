(() => {
  'use strict';

  const GIFTS = [
    ['almohada-antireflujo','Almohada antirreflujo','🛏️',''],
    ['coche','Coche','🚼',''],
    ['colecho','Colecho','🛌',''],
    ['banera','Bañera','🛁',''],
    ['fular','Fular','🧣',''],
    ['toallas-bano','Toallas de baño','🧺',''],
    ['corral-juego','Corral de juego','🧸',''],
    ['termometro-digital','Termómetro digital','🌡️',''],
    ['mantas','Mantas','☁️',''],
    ['champu-talco','Champú y talco para bebés','🧴',''],
    ['set-limpieza','Set de limpieza','🧼',''],
    ['toallas-humedas','Toallas húmedas sin alcohol (Water Wipes)','🧻',''],
    ['calentador-toallas','Calentador de toallas','♨️',''],
    ['biberones-anticolicos','Biberones anticólicos','🍼',''],
    ['cremas-aceite','Cremas y aceite para bebé','🧴',''],
    ['gorro-medias-baberos','Gorro, medias y baberos','🧦',''],
    ['mochila-panalera','Mochila pañalera','🎒',''],
    ['conjunto-primer-dia','Conjunto primer día','👕',''],
    ['manta-gruesa-algodon','Manta gruesa de algodón','🧶',''],
    ['manta-delgada-algodon','Manta delgada de algodón','🧵',''],
    ['panales-rn','Pañales RN','👶','Recién nacido'],
    ['panales-3-6m','Pañales 3 a 6 meses','🍼',''],
    ['panales-6-9m','Pañales 6 a 9 meses','🍼',''],
    ['juguetes-estimulacion','Juguetes variados de estimulación','🧩','']
  ].map(([id,name,emoji,note], index) => ({ id, name, emoji, note, sortOrder:index+1 }));

  const $ = (id) => document.getElementById(id);
  const cover = $('coverScreen');
  const invite = $('inviteScreen');
  const music = $('eventMusic');
  const musicToggle = $('musicToggle');
  const musicLabel = $('musicLabel');
  const guestNameInput = $('guestName');
  const rsvpForm = $('rsvpForm');
  const rsvpStatus = $('rsvpStatus');
  const giftList = $('giftList');
  const reserveButton = $('reserveGifts');
  const giftStatus = $('giftStatus');
  const giftCounter = $('giftCounter');
  const giftNotice = $('giftNotice');

  let supabaseClient = null;
  let guestId = null;
  let guestName = '';
  let attendanceConfirmed = false;
  let isDemoMode = true;
  let reservedGiftIds = new Set();
  let demoReservedGiftIds = new Set();
  // Mantiene visible el total reservado por este invitado durante esta visita.
  let myReservedGiftIds = new Set();
  let toastTimer = null;

  function toast(message) {
    const node = $('toast');
    node.textContent = message;
    node.classList.add('show');
    window.clearTimeout(toastTimer);
    toastTimer = window.setTimeout(() => node.classList.remove('show'), 4200);
  }

  function getSelectedGiftIds() {
    return [...giftList.querySelectorAll('input[type="checkbox"]:checked')].map(input => input.value);
  }

  function updateCounter() {
    const selectedCount = getSelectedGiftIds().length;
    const totalForThisVisit = myReservedGiftIds.size + selectedCount;
    giftCounter.innerHTML = `<strong>${totalForThisVisit}</strong><span>${totalForThisVisit === 1 ? 'regalo en tu lista' : 'regalos en tu lista'}</span>`;
    // El botón solo se habilita cuando hay una selección nueva pendiente de reservar.
    reserveButton.disabled = !attendanceConfirmed || selectedCount === 0;
  }

  function renderGifts() {
    giftList.innerHTML = '';
    GIFTS.forEach((gift, index) => {
      const reserved = reservedGiftIds.has(gift.id) || demoReservedGiftIds.has(gift.id);
      const label = document.createElement('label');
      label.className = `gift-option${reserved ? ' reserved' : ''}${attendanceConfirmed && !reserved ? '' : ' locked'}`;
      label.style.setProperty('--i', String(index));
      const input = document.createElement('input');
      input.type = 'checkbox';
      input.value = gift.id;
      input.disabled = reserved || !attendanceConfirmed;
      input.setAttribute('aria-label', `Seleccionar ${gift.name}`);
      input.addEventListener('change', () => {
        label.classList.toggle('selected', input.checked);
        updateCounter();
      });
      const check = document.createElement('span');
      check.className = 'gift-check';
      check.textContent = '×';
      const emoji = document.createElement('span');
      emoji.className = 'gift-emoji';
      emoji.textContent = gift.emoji;
      const text = document.createElement('span');
      text.className = 'gift-text';
      const name = document.createElement('span');
      name.className = 'gift-name';
      name.textContent = gift.name;
      text.appendChild(name);
      if (gift.note) {
        const note = document.createElement('span');
        note.className = 'gift-note';
        note.textContent = gift.note;
        text.appendChild(note);
      }
      if (reserved) {
        const note = document.createElement('span');
        note.className = 'gift-note';
        note.textContent = 'Ya reservado';
        text.appendChild(note);
      }
      label.append(input, check, emoji, text);
      giftList.appendChild(label);
    });
    updateCounter();
  }

  function showGiftMode() {
    giftNotice.textContent = isDemoMode
      ? 'Modo de vista previa: las marcas solo se guardan en este navegador. Conecta Supabase para compartir las reservas entre todos.'
      : 'Las marcas se comparten con todos los invitados. Cada regalo solo puede reservarse una vez.';
    giftStatus.textContent = isDemoMode
      ? 'Demostración local: todavía no se guardan reservas en una base de datos compartida.'
      : 'Selecciona uno o varios artículos y confirma tu reserva.';
    renderGifts();
  }

  async function connectDatabase() {
    const config = window.FRANCO_SUPABASE_CONFIG || {};
    const valid = typeof config.url === 'string' && /^https:\/\//.test(config.url)
      && typeof config.publishableKey === 'string'
      && config.publishableKey.length > 15
      && !config.publishableKey.toLowerCase().includes('pega');

    if (!valid || !window.supabase?.createClient) {
      isDemoMode = true;
      showGiftMode();
      return;
    }

    try {
      supabaseClient = window.supabase.createClient(config.url.replace(/\/$/, ''), config.publishableKey);
      const { data, error } = await supabaseClient.from('gift_reservations').select('gift_id');
      if (error) throw error;
      reservedGiftIds = new Set((data || []).map(row => row.gift_id));
      isDemoMode = false;
      showGiftMode();
      // Las nuevas reservas se reflejan en las páginas que tengan otros invitados abiertas.
      supabaseClient.channel('franco-gift-reservations')
        .on('postgres_changes', { event: '*', schema: 'public', table: 'gift_reservations' }, (payload) => {
          if (payload.eventType === 'INSERT' && payload.new?.gift_id) reservedGiftIds.add(payload.new.gift_id);
          if (payload.eventType === 'DELETE' && payload.old?.gift_id) reservedGiftIds.delete(payload.old.gift_id);
          renderGifts();
        })
        .subscribe();
    } catch (error) {
      console.error('Supabase connection error:', error);
      supabaseClient = null;
      isDemoMode = true;
      giftNotice.textContent = 'No pudimos conectar con la base de datos. Revisa la URL, la Publishable key y el SQL de Supabase.';
      giftStatus.textContent = 'La web está en modo de vista previa hasta corregir la conexión.';
      renderGifts();
    }
  }

  async function startMusic() {
    try {
      await music.play();
      musicToggle.setAttribute('aria-pressed', 'true');
      musicLabel.textContent = 'Música encendida';
    } catch (error) {
      musicToggle.setAttribute('aria-pressed', 'false');
      musicLabel.textContent = 'Añade tu MP3';
    }
  }

  $('acceptInvite').addEventListener('click', async () => {
    cover.hidden = true;
    cover.classList.remove('active');
    invite.hidden = false;
    invite.classList.add('active');
    window.scrollTo({ top: 0, behavior: 'smooth' });
    await startMusic();
  });

  musicToggle.addEventListener('click', async () => {
    if (music.paused) {
      await startMusic();
    } else {
      music.pause();
      musicToggle.setAttribute('aria-pressed', 'false');
      musicLabel.textContent = 'Música apagada';
    }
  });

  music.addEventListener('error', () => {
    musicToggle.setAttribute('aria-pressed', 'false');
    musicLabel.textContent = 'Añade tu MP3';
  });

  rsvpForm.addEventListener('submit', async (event) => {
    event.preventDefault();
    const name = guestNameInput.value.trim().replace(/\s+/g, ' ');
    if (name.length < 2) {
      toast('Escribe tu nombre para confirmar la asistencia.');
      guestNameInput.focus();
      return;
    }

    const button = $('confirmAttendance');
    button.disabled = true;
    button.textContent = 'REGISTRANDO...';

    try {
      if (supabaseClient && !isDemoMode) {
        const { data, error } = await supabaseClient.rpc('register_attendance', {
          p_guest_name: name,
          p_attending: true
        });
        if (error) throw error;
        guestId = data;
      } else {
        guestId = `demo-${Date.now()}-${Math.random().toString(16).slice(2)}`;
      }
      guestName = name;
      attendanceConfirmed = true;
      guestNameInput.readOnly = true;
      button.textContent = 'ASISTENCIA REGISTRADA ✓';
      rsvpStatus.textContent = isDemoMode
        ? `¡Gracias, ${guestName}! La confirmación es una demostración local. La base de datos aún no está conectada.`
        : `¡Gracias, ${guestName}! Tu asistencia quedó registrada. Ya puedes elegir tus regalos.`;
      rsvpStatus.classList.add('success-text');
      showGiftMode();
      toast(isDemoMode ? 'Confirmación de prueba registrada en esta vista.' : '¡Asistencia registrada correctamente!');
      $('giftsSection').scrollIntoView({ behavior: 'smooth', block: 'start' });
    } catch (error) {
      console.error('RSVP error:', error);
      button.disabled = false;
      button.textContent = 'INTENTAR DE NUEVO';
      toast('No se pudo guardar la asistencia. Revisa la conexión y vuelve a intentarlo.');
    }
  });

  reserveButton.addEventListener('click', async () => {
    if (!attendanceConfirmed || !guestId) {
      toast('Primero confirma tu asistencia.');
      return;
    }
    const selected = getSelectedGiftIds();
    if (!selected.length) {
      toast('Selecciona al menos un regalo.');
      return;
    }

    reserveButton.disabled = true;
    reserveButton.textContent = 'RESERVANDO...';
    try {
      if (supabaseClient && !isDemoMode) {
        const { data, error } = await supabaseClient.rpc('reserve_gifts', {
          p_guest_id: guestId,
          p_gift_ids: selected
        });
        if (error) throw error;
        const successes = (data || []).filter(row => row.reserved).map(row => row.gift_id);
        const conflicts = (data || []).filter(row => !row.reserved).map(row => row.gift_id);
        successes.forEach(id => {
          reservedGiftIds.add(id);
          myReservedGiftIds.add(id);
        });
        renderGifts();
        giftStatus.textContent = `${successes.length} regalo(s) reservado(s) a nombre de ${guestName}.${conflicts.length ? ` ${conflicts.length} ya habían sido elegidos por otra persona.` : ''}`;
        toast(conflicts.length ? 'Algunos regalos ya habían sido reservados. Revisa la lista.' : '¡Tus regalos quedaron reservados!');
      } else {
        selected.forEach(id => {
          demoReservedGiftIds.add(id);
          myReservedGiftIds.add(id);
        });
        renderGifts();
        giftStatus.textContent = `Vista previa: ${selected.length} regalo(s) marcados en este navegador para ${guestName}. No es una reserva compartida.`;
        toast('Selección de prueba realizada. Falta conectar Supabase.');
      }
    } catch (error) {
      console.error('Gift reservation error:', error);
      giftStatus.textContent = 'No se pudo completar la reserva. Actualiza la lista y vuelve a intentarlo.';
      toast('No se pudo guardar la selección. Comprueba tu conexión.');
      await refreshReservations();
    } finally {
      reserveButton.textContent = 'RESERVAR MIS REGALOS ↗';
      updateCounter();
    }
  });

  async function refreshReservations() {
    if (!supabaseClient || isDemoMode) return;
    try {
      const { data, error } = await supabaseClient.from('gift_reservations').select('gift_id');
      if (error) throw error;
      reservedGiftIds = new Set((data || []).map(row => row.gift_id));
      renderGifts();
    } catch (error) {
      console.error('Could not refresh reservations:', error);
    }
  }

  renderGifts();
  connectDatabase();
})();
