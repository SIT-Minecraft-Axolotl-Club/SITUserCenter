<?php

namespace Tests;

use App\Models\User;
use Illuminate\Foundation\Testing\DatabaseTransactions;

class SetAppLocaleTest extends TestCase
{
    use DatabaseTransactions;

    public function testUpdateUserLocale()
    {
        $user = User::factory()->create();

        // This is a hacky way.
        // We must call `get` first before set authentication,
        // since this let Laravel update the `Request` instance,
        // otherwise the event handler will be called first and
        // it won't be able to retrieve request information.
        $this->get('/?lang=en');
        $this->actingAs($user);

        $this->assertEquals('en', $user->fresh()->locale);
    }

    public function testSetAppLocale()
    {
        $user = User::factory()->create(['locale' => 'zh_CN']);

        event(new \Illuminate\Auth\Events\Authenticated('web', $user));
        $this->assertEquals('zh_CN', app()->getLocale());

        app()->setLocale('en');
    }

    public function testUpdateUserLocaleResolvesAlias()
    {
        $user = User::factory()->create();

        $this->get('/?lang=en_US');
        $this->actingAs($user);

        $this->assertEquals('en', $user->fresh()->locale);
    }

    public function testUnknownLocaleIsNotPersisted()
    {
        $user = User::factory()->create();

        $this->get('/?lang=zh_CN.name');
        $this->actingAs($user);

        $this->assertNull($user->fresh()->locale);
    }

    public function testUnknownLocaleDoesNotBreakThePage()
    {
        // Before validation, "zh_CN.name" passed Arr::has() as a dot path and
        // every page render of the affected account failed in filemtime().
        $this->get('/?lang=zh_CN.name')->assertOk();
        $this->get('/?lang=de_DE')->assertOk();
        $this->get('/?lang=ru')->assertOk();
    }
}
