import 'package:flutter/material.dart';

/// Fuentes del contenido y sus licencias.
class CreditsScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('Créditos')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Niveles del vocabulario', style: title),
          const SizedBox(height: 6),
          const Text(
            'La selección de palabras y sus niveles se guían por: The CEFR-J '
            'Wordlist Version 1.5. Compiled by Yukio Tono, Tokyo University '
            'of Foreign Studies. Retrieved from '
            'http://www.cefr-j.org/download.html.',
          ),
          const SizedBox(height: 20),
          Text('Traducciones y ejemplos', style: title),
          const SizedBox(height: 6),
          const Text(
            'Escritos para GALDI con ayuda de inteligencia artificial. '
            'Pueden contener errores.',
          ),
          const SizedBox(height: 20),
          Text('Transcripción fonética', style: title),
          const SizedBox(height: 6),
          const Text('Elaborada a partir de The CMU Pronouncing Dictionary.'),
          const SizedBox(height: 8),
          Text(_cmudictNotice, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () =>
                showLicensePage(context: context, applicationName: 'GALDI'),
            child: const Text('Licencias del software'),
          ),
        ],
      ),
    );
  }
}

const _cmudictNotice =
    'Copyright (C) 1993-2015 Carnegie Mellon University. All rights '
    'reserved.\n\n'
    'Redistribution and use in source and binary forms, with or without '
    'modification, are permitted provided that the following conditions are '
    'met:\n\n'
    '1. Redistributions of source code must retain the above copyright '
    'notice, this list of conditions and the following disclaimer. The '
    'contents of this file are deemed to be source code.\n\n'
    '2. Redistributions in binary form must reproduce the above copyright '
    'notice, this list of conditions and the following disclaimer in the '
    'documentation and/or other materials provided with the distribution.\n\n'
    'This work was supported in part by funding from the Defense Advanced '
    'Research Projects Agency, the Office of Naval Research and the '
    'National Science Foundation of the United States of America, and by '
    'member companies of the Carnegie Mellon Sphinx Speech Consortium. We '
    'acknowledge the contributions of many volunteers to the expansion and '
    'improvement of this dictionary.\n\n'
    "THIS SOFTWARE IS PROVIDED BY CARNEGIE MELLON UNIVERSITY ``AS IS'' AND "
    'ANY EXPRESSED OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, '
    'THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR '
    'PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL CARNEGIE MELLON UNIVERSITY '
    'NOR ITS EMPLOYEES BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, '
    'SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT '
    'LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, '
    'DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY '
    'THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT '
    '(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE '
    'OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.';
