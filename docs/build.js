// Builds the static site into ./build from each <year>/DayNN/{README.md,solution.nim}.
// Run from the repo root:  (cd docs && npm install) && node docs/build.js
//
// In GitHub Actions the site metadata comes from the environment; locally you
// can set BASE_PATH="" to browse ./build with any static file server.
const fs = require('fs');
const path = require('path');
const marked = require('marked');

const repository = process.env.GITHUB_REPOSITORY || 'me/adventofcode';
const [owner, repoName] = repository.split('/');
const author = process.env.AUTHOR || owner;
const repoUrl = `${process.env.GITHUB_SERVER_URL || 'https://github.com'}/${repository}`;
// GitHub Pages project sites are served from /<repo>/
const base = (process.env.BASE_PATH !== undefined ? process.env.BASE_PATH : `/${repoName}`).replace(/\/$/, '');
const outDir = path.join('build', 'site');
const siteUrl = (process.env.SITE_URL || `https://${owner}.github.io${base}`).replace(/\/$/, '');


function media(dir){
    const files = fs.readdirSync(dir);
    return files.filter(file => 
        path.extname(file).toLowerCase() === '.gif' || 
        path.extname(file).toLowerCase() === '.mp4' || 
        path.extname(file).toLowerCase() === '.jpg' || 
        path.extname(file).toLowerCase() === '.png' ||
        path.extname(file).toLowerCase() === '.html' ||
        path.extname(file).toLowerCase() === '.py' 
    ).map(file => path.join(dir, file));
}

function* findReadmes(dir) {
    const entries = fs.readdirSync(dir, { withFileTypes: true });

    for (const entry of entries) {
        if (entry.name.startsWith('.') || entry.name === 'node_modules' || entry.name === 'build') {
            continue;
        }
        const fullPath = path.join(dir, entry.name);

        if (entry.isDirectory()) {
            const match = fullPath.match(/(\d{4})\/Day(\d{1,2})/i);
            if (match) {
                const year = parseInt(match[1], 10);
                const day = parseInt(match[2], 10);

                // Check the directory for a readme.md file
                const readmePath = path.join(fullPath, 'README.md');
                const solutionPath = path.join(fullPath, 'solution.nim');
                const illustrationPath = path.join(fullPath, 'illustration.jpg');
                if (fs.existsSync(readmePath) && fs.existsSync(solutionPath)) {

                    const rawContent = fs.readFileSync(readmePath, 'utf8');

                    let name = '';
                    const match = rawContent.match(/^## --- Day \d+: (.+?) ---/);
                    if (match) {
                        name = match[1];
                    }

                    let lines = rawContent.split('\n');
                    while (lines.length > 0) {
                        let line = lines.shift();
                        if (line.match(/^## --- Day \d+: (.+?) ---/)) {
                            break;
                        }
                    }

                    
                    yield {
                        year,
                        day,
                        path: readmePath,
                        name: name,
                        notes: marked.parse(lines.join('\n')),
                        code: fs.readFileSync(solutionPath, 'utf8'),
                        illustration: fs.existsSync(illustrationPath) ? illustrationPath : 'docs/elf.jpg',
                        media: media(fullPath)
                    };
                }
            }

            // Recursively search within this directory
            yield* findReadmes(fullPath);
        }
    }
}


function copyDirectory(src, dest) {
    if (!fs.existsSync(src)) {
        throw new Error(`Source directory does not exist: ${src}`);
    }
  
    if (!fs.existsSync(dest)) {
      fs.mkdirSync(dest, { recursive: true });
    }
  
    const items = fs.readdirSync(src);
  
    items.forEach(item => {
      const srcPath = path.join(src, item);
      const destPath = path.join(dest, item);
  
      if (fs.statSync(srcPath).isDirectory()) {
        copyDirectory(srcPath, destPath);
      } else {
        fs.copyFileSync(srcPath, destPath);
      }
    });
  };


function loadTemplate(templatePath) {
    return fs.readFileSync(templatePath, 'utf8');
}


function fillTemplate(template, replacements) {
    return template.replace(/{{\s*([\w-]+)\s*}}/g, (_, key) => replacements[key] || '');
}

function generateYearPicker(year, day, yearToDays) {
    let options = '';
    for (let y of Object.keys(yearToDays).sort()){
        let lastDay =  yearToDays[y][yearToDays[y].length-1];
        let target = `${base}/${y}/${lastDay}/`
        options += `<a href="${target}">${y}</a>`
    }

    return `<nav class="dropdown">
            <input type="checkbox" id="dropdown-toggle" class="dropdown-toggle">
            <span class="current"><label id="dropdown-label" for="dropdown-toggle">${year}</label></span>
            <div class="dropdown-content">${options}</div>
        </nav>
     `;
}

function generateDayPicker(year, day, yearToDays) {
    let res = '';
    for (const i of yearToDays[year]) {
        const link = `<a href="${base}/${year}/${i}">${i.toString().padStart(2, '0')}</a>`;
        res +=  i == day ? `<span class="current">${link}</span>` : `<span>${link}</span>`;
    }
    return res;
}

function escapeHtml(st) {
    const map = {
        '&': '&amp;',
        '<': '&lt;',
        '>': '&gt;',
        '"': '&quot;',
        "'": '&#039;'
    };
    return st.replace(/[&<>"']/g, (char) => map[char]);
}

const template = loadTemplate('docs/template.html');
const redirectTemplate = loadTemplate('docs/redirect_template.html')

const yearToDays = {}; 
for (const { year, day } of findReadmes('.')) {
    if (!yearToDays[year]) {
        yearToDays[year] = [];
    }
    yearToDays[year].push(day);
}

for(const year of Object.keys(yearToDays)){
    yearToDays[year] = yearToDays[year].sort((a,b) => a-b);
}

if (Object.keys(yearToDays).length === 0) {
    console.log('No solutions with a README.md found, nothing to build.');
    fs.mkdirSync(outDir, { recursive: true });
    fs.writeFileSync(path.join(outDir, 'index.html'), '<!DOCTYPE html><p>Nothing here yet.</p>');
    process.exit(0);
}

const lastYear = Math.max(...Object.keys(yearToDays))
const lastDay = Math.max(...yearToDays[lastYear]);

copyDirectory('docs/static', outDir);

const filledRedirectTemplate = fillTemplate(redirectTemplate, {
    'default-page': `${base}/${lastYear}/${lastDay}/`,
    base,
});

fs.writeFileSync(path.join(outDir, 'index.html'), filledRedirectTemplate);
fs.writeFileSync(path.join(outDir, '404.html'), filledRedirectTemplate);

const currentYear = new Date().getFullYear();
// Iterate over readme.md files and print filled templates
for (const { year, day, name, notes, code, illustration, media } of findReadmes('.')) {
    const filledHtml = fillTemplate(template, {
        url: `${siteUrl}/${year}/${day}/`,
        base,
        author,
        'author-url': `https://github.com/${owner}`,
        'repo-url': repoUrl,
        'problem-id': `${year}/${day}`,
        'problem-name': `${name}`,
        'year-picker': generateYearPicker(year,day, yearToDays),
        'day-picker': generateDayPicker(year, day, yearToDays),
        'current-year': `${currentYear}`,
        notes,
        code: escapeHtml(code),
    });
    const dst = `${outDir}/${year}/${day}`;
    fs.mkdirSync(dst, { recursive: true });
    fs.writeFileSync(path.join(dst, 'index.html'), filledHtml);
    fs.copyFileSync(illustration, path.join(dst, 'illustration.jpg'));
    for(let file of media) {
        fs.copyFileSync(file, path.join(dst, path.basename(file)));
    }
}

