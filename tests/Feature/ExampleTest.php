<?php

it('returns a successful response for the home page', function () {
    $response = $this->get('/');

    $response->assertStatus(200);
});

it('returns a 404 response for the removed design system preview page', function () {
    $this->get('/design-system')->assertNotFound();
});

it('returns a 404 response for unknown routes', function () {
    $response = $this->get('/non-existent-route');

    $response->assertStatus(404);
});
